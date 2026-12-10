import Foundation

/// WCAG 2.x colour contrast, as pure functions so lane colours can be checked
/// against the canvas in unit tests rather than by eye.
///
/// See `docs/MATH.md` §7a.
enum ContrastMath {
    /// A gamma-encoded sRGB colour, components in 0…1.
    struct RGB: Equatable, Sendable {
        var red: Double
        var green: Double
        var blue: Double

        /// From 0xRRGGBB, the form `SVPalette` uses.
        init(hex: UInt32) {
            red = Double((hex >> 16) & 0xFF) / 255
            green = Double((hex >> 8) & 0xFF) / 255
            blue = Double(hex & 0xFF) / 255
        }

        init(red: Double, green: Double, blue: Double) {
            self.red = red
            self.green = green
            self.blue = blue
        }
    }

    /// HSB (HSV) → sRGB, the same conversion `Color(hue:saturation:brightness:)` uses.
    ///
    /// With \(h' = 6h\), \(c = b \cdot s\), \(x = c\,(1 - |h' \bmod 2 - 1|)\), \(m = b - c\):
    /// pick \((c, x, 0)\) permuted by sector \(\lfloor h' \rfloor\), then add \(m\).
    static func rgb(hue: Double, saturation: Double, brightness: Double) -> RGB {
        let sector = (hue - hue.rounded(.down)) * 6
        let chroma = brightness * saturation
        let second = chroma * (1 - abs(sector.truncatingRemainder(dividingBy: 2) - 1))
        let off = brightness - chroma
        let top = chroma + off
        let mid = second + off
        return switch Int(sector) {
        case 0: RGB(red: top, green: mid, blue: off)
        case 1: RGB(red: mid, green: top, blue: off)
        case 2: RGB(red: off, green: top, blue: mid)
        case 3: RGB(red: off, green: mid, blue: top)
        case 4: RGB(red: mid, green: off, blue: top)
        default: RGB(red: top, green: off, blue: mid)
        }
    }

    /// WCAG relative luminance: linearize each channel
    /// (\(c \le 0.04045 ? c/12.92 : ((c+0.055)/1.055)^{2.4}\)), then
    /// \(L = 0.2126R + 0.7152G + 0.0722B\).
    static func relativeLuminance(_ color: RGB) -> Double {
        func linear(_ channel: Double) -> Double {
            channel <= 0.040_45 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(color.red) + 0.7152 * linear(color.green) + 0.0722 * linear(color.blue)
    }

    /// WCAG contrast ratio \((L_1 + 0.05) / (L_2 + 0.05)\), lighter over darker:
    /// 1 (identical) … 21 (black on white). AA text needs 4.5, AAA 7.
    static func contrastRatio(_ first: RGB, _ second: RGB) -> Double {
        let lumA = relativeLuminance(first)
        let lumB = relativeLuminance(second)
        return (max(lumA, lumB) + 0.05) / (min(lumA, lumB) + 0.05)
    }
}
