@testable import SoundView
import Testing

struct OverlapAddTests {
    @Test func hannWindowIsZeroAtEndsAndPositiveInMiddle() throws {
        let window = OverlapAdd.hannWindow(length: 8)
        #expect(window.count == 8)
        let first = try #require(window.first)
        #expect(abs(first) <= 0.001)
        #expect(window[window.count / 2] > 0.9)
    }

    @Test func normalizeDividesByWeights() {
        let normalized = OverlapAdd.normalize(output: [2, 4], weights: [2, 2])
        #expect(abs(normalized[0] - 1) <= 0.0001)
        #expect(abs(normalized[1] - 2) <= 0.0001)
    }
}
