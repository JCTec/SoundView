import Foundation
@testable import SoundView
import Testing

struct STFTTests {
    @Test func roundTripReconstructsSine() throws {
        let stft = try #require(STFT(nfft: 1_024))
        let sampleCount = 8_192
        let signal = (0..<sampleCount).map { index in
            Float(sin(2 * .pi * 440 * Double(index) / 44_100))
        }

        let spectrum = stft.forward(signal)
        let reconstructed = stft.inverse(spectrum, sampleCount: sampleCount)

        // Skip the first/last window where analysis padding dominates.
        let margin = 1_024
        for index in margin..<(sampleCount - margin) {
            #expect(
                abs(reconstructed[index] - signal[index]) <= 0.01,
                "sample \(index)"
            )
        }
    }

    @Test func roundTripSilenceStaysSilent() throws {
        let stft = try #require(STFT(nfft: 1_024))
        let silence = [Float](repeating: 0, count: 4_096)
        let out = stft.inverse(stft.forward(silence), sampleCount: silence.count)
        #expect(out.allSatisfy { abs($0) < 1e-6 })
    }

    @Test func spectrumShape() throws {
        let stft = try #require(STFT(nfft: 1_024))
        let spectrum = stft.forward([Float](repeating: 0.5, count: 2_048))
        #expect(spectrum.binCount == 513)
        #expect(spectrum.frameCount == 8) // ceil(2048 / 256)
        #expect(spectrum.real.count == spectrum.frameCount * spectrum.binCount)
    }

    @Test func rejectsNonPowerOfTwo() {
        #expect(STFT(nfft: 1_000) == nil)
    }
}
