import SwiftUI

/// Turns the time ruler into the timeline's single assistive element: VoiceOver
/// reads "Playback position, 1 minute, 20 seconds of 5 minutes" and swiping
/// up or down steps through the song; with a keyboard (Full Keyboard Access,
/// the Mac's Tab focus), the arrow keys do the same.
///
/// The ruler and wave canvases stay hidden; this one element, laid over the
/// ruler, stands in for them so there's exactly one place to seek from.
private struct SVPlaybackPositionElement: ViewModifier {
    let position: TimeInterval
    let duration: TimeInterval
    let onStep: (AccessibilityAdjustmentDirection) -> Void

    func body(content: Content) -> some View {
        // An overlay, not a wrapper: the ruler marks itself hidden, and that
        // would hide a wrapping element along with it.
        content.overlay {
            element
        }
    }

    private var element: some View {
        Color.clear
            .contentShape(.rect)
            .focusable()
            .onKeyPress(.rightArrow) {
                onStep(.increment)
                return .handled
            }
            .onKeyPress(.leftArrow) {
                onStep(.decrement)
                return .handled
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Playback position", comment: "VoiceOver label for the adjustable timeline"))
            .accessibilityValue(TimeFormatting.spokenPosition(position, of: duration))
            .accessibilityHint(Text(
                "Swipe up or down to move through the song.",
                comment: "VoiceOver hint for the adjustable timeline"
            ))
            .accessibilityAdjustableAction(onStep)
            .accessibilityIdentifier(A11yID.Stem.timeline)
    }
}

extension View {
    /// Make this view the adjustable playback-position element (see
    /// `SVPlaybackPositionElement`). `onStep` seeks one step either way.
    func svPlaybackPosition(
        position: TimeInterval,
        duration: TimeInterval,
        onStep: @escaping (AccessibilityAdjustmentDirection) -> Void
    ) -> some View {
        modifier(SVPlaybackPositionElement(position: position, duration: duration, onStep: onStep))
    }
}
