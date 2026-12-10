@testable import SoundView
import Testing

struct PeakDecimationTests {
    @Test func emptySamples() {
        #expect(PeakDecimation.minMaxPeaks(samples: [], bucketCount: 10).isEmpty)
    }

    @Test func knownMinMax() {
        let samples: [Float] = [-1, 0, 1, 0.5, -0.5, 0.25]
        let peaks = PeakDecimation.minMaxPeaks(samples: samples, bucketCount: 2)
        #expect(peaks.count == 2)
        #expect(abs(peaks[0].min + 1) <= 0.0001)
        #expect(abs(peaks[0].max - 1) <= 0.0001)
    }

    @Test func chunkedHigherOrder() {
        let chunks = [1, 2, 3, 4, 5].chunked(into: 2)
        #expect(chunks.count == 3)
        #expect(chunks.last == [5])
    }
}
