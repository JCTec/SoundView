import AVFoundation
import XCTest
@testable import SoundView

/// Smoke tests against the synthetic AAC clip (`tools/make_test_fixture.py`):
/// it decodes, has the shape the generator promises, and carries signal.
final class AudioFixtureTests: XCTestCase {
    func testFixtureIsPresentAndReadable() throws {
        let url = TestFixtures.clipURL
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
        XCTAssertEqual(url.pathExtension.lowercased(), TestFixtures.clipExtension)
    }

    func testFixtureLoadsWithAVAudioFile() throws {
        let url = TestFixtures.clipURL
        let file = try AVAudioFile(forReading: url)
        let format = file.processingFormat

        XCTAssertEqual(format.sampleRate, 44_100, accuracy: 0.1)
        XCTAssertEqual(format.channelCount, 2)

        let duration = Double(file.length) / format.sampleRate
        XCTAssertEqual(
            duration,
            TestFixtures.clipDuration,
            accuracy: 0.1,
            "Duration should match the generated 10 s clip"
        )
        XCTAssertGreaterThan(file.length, 0)
    }

    func testFixtureDurationUsefulForViewportMath() throws {
        let url = TestFixtures.clipURL
        let file = try AVAudioFile(forReading: url)
        let duration = Double(file.length) / file.processingFormat.sampleRate

        // Mid-song scrub window should stay centered without clamping past EOF.
        let range = ViewportMath.visibleRange(
            playhead: duration / 2,
            mediaDuration: duration,
            visibleDuration: 4
        )
        XCTAssertEqual(range.duration, 4, accuracy: 0.01)
        XCTAssertGreaterThan(range.start, 0)
        XCTAssertLessThan(range.end, duration)
    }

    func testPeakDecimationFromDecodedSnippet() throws {
        let url = TestFixtures.clipURL
        let file = try AVAudioFile(forReading: url)
        let frameCount = min(AVAudioFrameCount(file.length), 44_100) // 1 second
        guard let buffer = AVAudioPCMBuffer(
            pcmFormat: file.processingFormat,
            frameCapacity: frameCount
        ) else {
            return XCTFail("Could not allocate PCM buffer")
        }
        try file.read(into: buffer)
        guard let channel = buffer.floatChannelData?[0] else {
            return XCTFail("Missing float channel data")
        }

        let samples = Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
        let peaks = PeakDecimation.minMaxPeaks(samples: samples, bucketCount: 100)
        XCTAssertEqual(peaks.count, 100)
        // The generator lays a noise floor under everything: never digital silence.
        let hasEnergy = peaks.contains { abs($0.min) > 0.001 || abs($0.max) > 0.001 }
        XCTAssertTrue(hasEnergy, "Expected audible energy in the first second of the clip")
    }
}
