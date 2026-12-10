import Foundation
@testable import SoundView
import Testing

struct ContrastMathTests {
    private let black = ContrastMath.RGB(hex: 0x00_00_00)
    private let white = ContrastMath.RGB(hex: 0xFF_FF_FF)

    @Test func blackOnWhiteIsTwentyOne() {
        #expect(abs(ContrastMath.contrastRatio(black, white) - 21) < 0.001)
        #expect(abs(ContrastMath.contrastRatio(white, black) - 21) < 0.001)
    }

    @Test func identicalColoursAreOne() {
        let grey = ContrastMath.RGB(hex: 0x77_77_77)
        #expect(abs(ContrastMath.contrastRatio(grey, grey) - 1) < 0.0001)
    }

    /// #777777 on white is the textbook 4.48:1 near-miss for AA.
    @Test func knownGreyOnWhite() {
        let ratio = ContrastMath.contrastRatio(ContrastMath.RGB(hex: 0x77_77_77), white)
        #expect(abs(ratio - 4.48) < 0.01)
    }

    @Test func hsbPrimariesAndGreys() {
        #expect(ContrastMath.rgb(hue: 0, saturation: 1, brightness: 1) == .init(red: 1, green: 0, blue: 0))
        #expect(ContrastMath.rgb(hue: 1.0 / 3, saturation: 1, brightness: 1) == .init(red: 0, green: 1, blue: 0))
        #expect(ContrastMath.rgb(hue: 2.0 / 3, saturation: 1, brightness: 1) == .init(red: 0, green: 0, blue: 1))
        #expect(ContrastMath.rgb(hue: 0.4, saturation: 0, brightness: 0.5) == .init(red: 0.5, green: 0.5, blue: 0.5))
    }
}
