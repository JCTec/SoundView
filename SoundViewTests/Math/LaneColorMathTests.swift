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

/// Lane colours are used as text (stem names) on the canvas and lane surface.
/// Indices 0..<6 cover the largest stem mode.
struct LaneColorContrastTests {
    private let backgrounds = [
        ContrastMath.RGB(hex: SVPalette.pine950Hex),
        ContrastMath.RGB(hex: SVPalette.pine900Hex),
    ]

    @Test(arguments: 0..<6)
    func standardLaneColoursPassAA(index: Int) {
        let lane = LaneColorMath.rgb(forStemIndex: index)
        for background in backgrounds {
            #expect(ContrastMath.contrastRatio(lane, background) >= 4.5, "lane \(index)")
        }
    }

    @Test(arguments: 0..<6)
    func increasedContrastLaneColoursPassAAA(index: Int) {
        let lane = LaneColorMath.rgb(forStemIndex: index, highContrast: true)
        for background in backgrounds {
            #expect(ContrastMath.contrastRatio(lane, background) >= 7, "lane \(index)")
        }
    }
}
