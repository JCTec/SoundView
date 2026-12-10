import SwiftUI

/// Placeholder while a lane's peaks decode: ghost bars in the lane color with a
/// soft highlight sweeping through — clearly "loading", never "broken".
/// Cross-fades into `SVWaveformCanvas` when the real pyramid lands.
///
/// With Reduce Motion on, the sweep stops: the ghost bars draw once, at a
/// steady brightness, and nothing redraws until the real waveform arrives.
struct SVLoadingWave: View {
    var color: Color = Color.sv.accent

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if reduceMotion {
                Canvas { context, size in
                    draw(in: &context, size: size, sweepX: nil)
                }
            } else {
                TimelineView(.animation(minimumInterval: 1 / 30)) { timeline in
                    Canvas { context, size in
                        let phase = timeline.date.timeIntervalSinceReferenceDate
                            .truncatingRemainder(dividingBy: 2.4) / 2.4
                        let sweepX = CGFloat(phase) * (size.width * 1.4) - size.width * 0.2
                        draw(in: &context, size: size, sweepX: sweepX)
                    }
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Loading waveform", comment: "VoiceOver label while a stem's waveform decodes"))
    }

    /// Ghost bars; `sweepX` is the highlight's centre, or `nil` for a static frame.
    private func draw(in context: inout GraphicsContext, size: CGSize, sweepX: CGFloat?) {
        let mid = size.height / 2
        let step = SVWaveMetrics.barStep
        var x: CGFloat = 0
        var index = 0
        while x < size.width {
            // Deterministic ghost heights — calm, wave-like, no flicker.
            let unit = abs(sin(Double(index) * 0.35)) * 0.5 + 0.15
            let barHeight = max(2, CGFloat(unit) * size.height * 0.5)
            let highlight = sweepX.map { max(0, 1 - abs(x - $0) / 120) } ?? 0.4
            let alpha = 0.14 + 0.22 * Double(highlight)
            let rect = CGRect(
                x: x, y: mid - barHeight / 2,
                width: SVWaveMetrics.barWidth, height: barHeight
            )
            context.fill(
                Path(roundedRect: rect, cornerRadius: SVWaveMetrics.barWidth / 2),
                with: .color(color.opacity(alpha))
            )
            x += step
            index += 1
        }
    }
}

#Preview {
    VStack(spacing: SVSpacing.md) {
        SVLoadingWave(color: LaneColorMath.color(forStemIndex: 0))
            .frame(height: 72)
        SVLoadingWave(color: LaneColorMath.color(forStemIndex: 1))
            .frame(height: 72)
    }
    .padding()
    .background(Color.sv.canvas)
}
