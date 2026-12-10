@testable import SoundView
import Testing

struct LaneColorMathTests {
    @Test func deterministicHues() {
        let a = LaneColorMath.hueDegrees(forStemIndex: 3)
        let b = LaneColorMath.hueDegrees(forStemIndex: 3)
        #expect(abs(a - b) <= 0.0001)
    }

    @Test func skipsRedBand() {
        for index in 0..<24 {
            let hue = LaneColorMath.hueDegrees(forStemIndex: index)
            #expect(!LaneColorMath.isInRedBand(hue), "index \(index) hue \(hue)")
        }
    }
}
