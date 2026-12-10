@testable import SoundView
import Testing

struct TrimMathTests {
    @Test func swapsInvertedHandles() {
        let range = TrimMath.normalized(start: 10, end: 2, mediaDuration: 20)
        #expect(abs(range.start - 2) <= 0.0001)
        #expect(abs(range.end - 10) <= 0.0001)
    }

    @Test func clampsToMedia() {
        let range = TrimMath.normalized(start: -5, end: 100, mediaDuration: 50)
        #expect(abs(range.start) <= 0.0001)
        #expect(abs(range.end - 50) <= 0.0001)
    }
}
