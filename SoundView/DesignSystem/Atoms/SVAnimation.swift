import SwiftUI

/// Motion tokens — durations and springs. Features never hardcode animation values.
///
/// Reduce Motion: anything that moves, scales or slides goes through
/// `motion(_:reduceMotion:)` or `transition(_:reduceMotion:)`, which turn movement
/// into an instant change or a plain cross-fade. Opacity and color changes
/// (`stateFlip`) aren't motion and stay as they are.
enum SVAnimation {
    /// Quick state flips: mute dim, solo tint, selection.
    static let stateFlip = Animation.easeOut(duration: 0.18)
    /// Panel / chrome transitions.
    static let chrome = Animation.easeInOut(duration: 0.25)
    /// Bouncy affordances: chips, knobs.
    static let spring = Animation.spring(duration: 0.35, bounce: 0.2)
    /// Zoom settle after pinch ends.
    static let zoomSettle = Animation.easeOut(duration: 0.2)

    /// `animation`, or no animation when Reduce Motion is on.
    static func motion(_ animation: Animation, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : animation
    }

    /// `transition`, or a plain cross-fade when Reduce Motion is on.
    static func transition(_ transition: AnyTransition, reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : transition
    }
}
