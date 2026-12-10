import SwiftUI

/// Deterministic lane hues from Fern (~150°), golden-angle steps, skip red band.
///
/// Brightness and saturation are tuned so every lane colour clears WCAG AA
/// (4.5:1) as text on the Pine canvas and surface, and AAA (7:1) under
/// Increase Contrast. `LaneColorMathTests` holds both thresholds.
///
/// See `docs/MATH.md` §7.
enum LaneColorMath {
    private static let fernHue: Double = 150
    private static let goldenAngle: Double = 137.508

    private struct Tone {
        let saturation: Double
        let brightness: Double
    }

    private static let standard = Tone(saturation: 0.45, brightness: 0.75)
    /// Increase Contrast: same hues, lighter and less saturated.
    private static let highContrast = Tone(saturation: 0.30, brightness: 0.92)

    /// Stable color for stem index `n` (0-based).
    static func color(forStemIndex index: Int, highContrast: Bool = false) -> Color {
        let rgb = rgb(forStemIndex: index, highContrast: highContrast)
        return Color(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue)
    }

    /// The same colour as components, for contrast checks.
    static func rgb(forStemIndex index: Int, highContrast: Bool = false) -> ContrastMath.RGB {
        let tone = highContrast ? Self.highContrast : standard
        return ContrastMath.rgb(
            hue: hueDegrees(forStemIndex: index) / 360,
            saturation: tone.saturation,
            brightness: tone.brightness
        )
    }

    static func hueDegrees(forStemIndex index: Int) -> Double {
        var hue = (fernHue + Double(index) * goldenAngle)
            .truncatingRemainder(dividingBy: 360)
        if hue < 0 { hue += 360 }

        // Skip record-red band [345°, 20°].
        var guardCounter = 0
        while isInRedBand(hue), guardCounter < 12 {
            hue = (hue + goldenAngle).truncatingRemainder(dividingBy: 360)
            if hue < 0 { hue += 360 }
            guardCounter += 1
        }
        return hue
    }

    static func isInRedBand(_ hue: Double) -> Bool {
        hue >= 345 || hue <= 20
    }
}
