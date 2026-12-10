import SwiftUI

/// Per-lane Mute / Solo pair. Stateless — values in, actions out (single source of
/// truth lives in the player model). M fills Amber when on; S fills Fern (design §03).
///
/// State never rests on colour alone: off is a hollow ring, on is a filled disc,
/// and VoiceOver hears "Mute Vocals, selected". Increase Contrast thickens the ring.
struct SVMuteSoloButtons: View {
    /// The lane's display name, so labels say which stem ("Mute Vocals").
    let stemName: String
    let isMuted: Bool
    let isSoloed: Bool
    let onMute: () -> Void
    let onSolo: () -> Void

    var body: some View {
        HStack(spacing: SVSpacing.xs) {
            SVLaneToggleButton(
                letter: "M",
                isOn: isMuted,
                onColor: Color.sv.edit,
                label: String(localized: "Mute \(stemName)", comment: "VoiceOver label: mute button for a stem"),
                shortLabel: String(localized: "Mute"),
                identifier: "mute",
                action: onMute
            )
            SVLaneToggleButton(
                letter: "S",
                isOn: isSoloed,
                onColor: Color.sv.accent,
                label: String(localized: "Solo \(stemName)", comment: "VoiceOver label: solo button for a stem"),
                shortLabel: String(localized: "Solo"),
                identifier: "solo",
                action: onSolo
            )
        }
    }
}

/// One round M or S toggle, private to the pair.
private struct SVLaneToggleButton: View {
    let letter: String
    let isOn: Bool
    let onColor: Color
    /// Full label with the stem name; `shortLabel` is a Voice Control alias.
    let label: String
    let shortLabel: String
    let identifier: String
    let action: () -> Void

    /// Hit target grows with the headline font; 44 pt at the default size.
    @ScaledMetric(relativeTo: .headline) private var hitSize: CGFloat = SVSpacing.minHit
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast

    private var ringWidth: CGFloat {
        contrast == .increased ? SVSpacing.hairline * 2 : SVSpacing.hairline
    }

    var body: some View {
        Button(action: action) {
            Text(verbatim: letter)
                .font(SVTypography.headline.monospaced())
                .frame(width: hitSize, height: hitSize)
                .foregroundStyle(isOn ? Color.sv.canvas : Color.sv.textPrimary)
                .background {
                    if isOn {
                        Circle().fill(onColor)
                    } else {
                        Circle().strokeBorder(Color.sv.textSecondary, lineWidth: ringWidth)
                    }
                }
                .animation(SVAnimation.motion(SVAnimation.stateFlip, reduceMotion: reduceMotion), value: isOn)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityInputLabels([Text(verbatim: label), Text(verbatim: shortLabel)])
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}

#Preview {
    HStack(spacing: SVSpacing.lg) {
        SVMuteSoloButtons(stemName: "Vocals", isMuted: false, isSoloed: false, onMute: {}, onSolo: {})
        SVMuteSoloButtons(stemName: "Vocals", isMuted: true, isSoloed: false, onMute: {}, onSolo: {})
        SVMuteSoloButtons(stemName: "Vocals", isMuted: false, isSoloed: true, onMute: {}, onSolo: {})
    }
    .padding()
    .background(Color.sv.canvas)
}
