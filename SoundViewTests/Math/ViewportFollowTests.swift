import Foundation
@testable import SoundView
import Testing

/// Amendment A1 — left-anchored follow playhead (docs/UI_PLAN.md).
struct ViewportFollowTests {
    private let window: TimeInterval = 12 // default zoom
    private var lead: TimeInterval { window * ViewportMath.followAnchor }

    // MARK: - Window

    @Test func windowHoldsAtZeroBeforeAnchor() {
        let range = ViewportMath.followRange(playhead: 1, visibleDuration: window)
        #expect(abs(range.start) <= 0.0001)
        #expect(abs(range.end - window) <= 0.0001)
    }

    @Test func windowScrollsOncePlayheadPassesAnchor() {
        let playhead: TimeInterval = 60
        let range = ViewportMath.followRange(playhead: playhead, visibleDuration: window)
        #expect(abs(range.start - (playhead - lead)) <= 0.0001)
        #expect(abs(range.duration - window) <= 0.0001)
    }

    // MARK: - Needle

    @Test func needleTravelsFromLeftAtSongStart() {
        let width: CGFloat = 1_000
        #expect(
            abs(ViewportMath.followNeedleX(playhead: 0, visibleDuration: window, width: width)) <= 0.01
        )
        // Halfway to the anchor lead → halfway to the anchor x.
        let x = ViewportMath.followNeedleX(playhead: lead / 2, visibleDuration: window, width: width)
        #expect(abs(x - width * ViewportMath.followAnchor / 2) <= 0.5)
    }

    @Test func needlePinsAtAnchorAfterLead() {
        let width: CGFloat = 1_000
        let anchorX = width * ViewportMath.followAnchor
        for playhead in [lead, 30, 120, 500] {
            let x = ViewportMath.followNeedleX(playhead: playhead, visibleDuration: window, width: width)
            #expect(abs(x - anchorX) <= 0.01, "needle must pin at anchor for playhead \(playhead)")
        }
    }

    @Test func needleMatchesWindowMapping() {
        // Where the needle pins, timeToX(playhead) inside followRange must agree.
        let playhead: TimeInterval = 90
        let width: CGFloat = 800
        let range = ViewportMath.followRange(playhead: playhead, visibleDuration: window)
        let mapped = ViewportMath.timeToX(time: playhead, visible: range, width: width)
        let pinned = ViewportMath.followNeedleX(playhead: playhead, visibleDuration: window, width: width)
        #expect(abs(mapped - pinned) <= 0.01)
    }

    // MARK: - Pan clamping

    @Test func panClampAllowsSmallLeadIn() {
        let clamped = ViewportMath.clampedPanStart(
            -100, visibleDuration: window, mediaDuration: 300
        )
        #expect(abs(clamped + window * ViewportMath.followAnchor) <= 0.0001)
    }

    @Test func panClampKeepsEndReachable() {
        let clamped = ViewportMath.clampedPanStart(
            1_000, visibleDuration: window, mediaDuration: 300
        )
        #expect(abs(clamped - (300 - window * (1 - ViewportMath.followAnchor))) <= 0.0001)
    }

    @Test func panClampPassesThroughMidRange() {
        let clamped = ViewportMath.clampedPanStart(
            100, visibleDuration: window, mediaDuration: 300
        )
        #expect(abs(clamped - 100) <= 0.0001)
    }
}
