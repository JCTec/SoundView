import SwiftUI

/// "Solo" / "Muted" tag beside a lane's name, so a lane's state is written
/// down, not only implied by tint or dimming (Differentiate Without Colour).
///
/// Hidden from VoiceOver: the lane's waveform value and the M/S buttons'
/// selected trait already say the same thing.
struct SVLaneStateBadge: View {
    enum State {
        case soloed
        case muted
    }

    let state: State

    /// Solo beats mute (as in `MixMatrix`), so a soloed lane shows "Solo".
    init?(isMuted: Bool, isSoloed: Bool) {
        if isSoloed {
            state = .soloed
        } else if isMuted {
            state = .muted
        } else {
            return nil
        }
    }

    var body: some View {
        Text(title)
            .font(SVTypography.caption.bold())
            .textCase(.uppercase)
            .foregroundStyle(Color.sv.canvas)
            .padding(.horizontal, SVSpacing.xs)
            .padding(.vertical, SVSpacing.hairline)
            .background(fill, in: .rect(cornerRadius: SVRadius.badge))
            .accessibilityHidden(true)
    }

    private var title: LocalizedStringResource {
        switch state {
        case .soloed: LocalizedStringResource("Solo", comment: "Lane badge: this stem is soloed")
        case .muted: LocalizedStringResource("Muted", comment: "Lane badge: this stem is muted")
        }
    }

    /// Matches the button that set it: S fills Fern, M fills Amber.
    private var fill: Color {
        switch state {
        case .soloed: Color.sv.accent
        case .muted: Color.sv.edit
        }
    }
}

#Preview {
    HStack {
        SVLaneStateBadge(isMuted: false, isSoloed: true)
        SVLaneStateBadge(isMuted: true, isSoloed: false)
    }
    .padding()
    .background(Color.sv.canvas)
}
