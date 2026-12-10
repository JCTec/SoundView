import SwiftUI

/// Per-lane Mute / Solo pair. Stateless — values in, actions out (single source of
/// truth lives in the player model). M fills Amber when on; S fills Fern (design §03).
struct SVMuteSoloButtons: View {
    let isMuted: Bool
    let isSoloed: Bool
    let onMute: () -> Void
    let onSolo: () -> Void

    /// Hit target grows with the headline font; 44 pt at the default size.
    @ScaledMetric(relativeTo: .headline) private var hitSize: CGFloat = SVSpacing.minHit
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: SVSpacing.xs) {
            toggleButton(
                title: "M",
                isOn: isMuted,
                onColor: Color.sv.edit,
                label: "Mute",
                identifier: "mute",
                action: onMute
            )
            toggleButton(
                title: "S",
                isOn: isSoloed,
                onColor: Color.sv.accent,
                label: "Solo",
                identifier: "solo",
                action: onSolo
            )
        }
    }

    private func toggleButton(
        title: String,
        isOn: Bool,
        onColor: Color,
        label: LocalizedStringResource,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(SVTypography.headline.monospaced())
                .frame(width: hitSize, height: hitSize)
                .foregroundStyle(isOn ? Color.sv.canvas : Color.sv.textPrimary)
                .background(isOn ? onColor : Color.sv.surface, in: Circle())
                .animation(SVAnimation.motion(SVAnimation.stateFlip, reduceMotion: reduceMotion), value: isOn)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}

#Preview {
    HStack(spacing: SVSpacing.lg) {
        SVMuteSoloButtons(isMuted: false, isSoloed: false, onMute: {}, onSolo: {})
        SVMuteSoloButtons(isMuted: true, isSoloed: false, onMute: {}, onSolo: {})
        SVMuteSoloButtons(isMuted: false, isSoloed: true, onMute: {}, onSolo: {})
    }
    .padding()
    .background(Color.sv.canvas)
}
