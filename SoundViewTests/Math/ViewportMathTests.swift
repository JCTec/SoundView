import Foundation
@testable import SoundView
import Testing

struct ViewportMathTests {
    @Test func visibleRangeCentersPlayhead() {
        let range = ViewportMath.visibleRange(
            playhead: 50,
            mediaDuration: 100,
            visibleDuration: 20
        )
        #expect(abs(range.start - 40) <= 0.001)
        #expect(abs(range.end - 60) <= 0.001)
    }

    @Test func timePixelRoundTrip() {
        let visible = ViewportMath.Range(start: 10, end: 30)
        let width: CGFloat = 300
        let time: TimeInterval = 20
        let x = ViewportMath.timeToX(time: time, visible: visible, width: width)
        let back = ViewportMath.xToTime(x: x, visible: visible, width: width)
        #expect(abs(back - time) <= 0.0001)
        #expect(abs(x - 150) <= 0.001)
    }

    @Test func zoomClamps() {
        let next = ViewportMath.visibleDurationAfterZoom(
            currentVisibleDuration: 10,
            factor: 1_000,
            minDuration: 0.05,
            maxDuration: 600
        )
        // 10 / 1000 = 0.01 → clamped up to minDuration
        #expect(abs(next - 0.05) <= 0.0001)
    }

    @Test func playheadIsCenter() {
        #expect(ViewportMath.playheadX(width: 400) == 200)
    }
}
