@testable import SoundView
import Testing

/// ⌥1…⌥6 / ⌥⇧1…⌥⇧6 map to lanes in display order; nothing past six.
struct LaneShortcutTests {
    @Test func firstSixLanesGetDigitsOneToSix() {
        let digits = (0..<6).compactMap(LaneShortcut.digit(forLaneOrder:))
        #expect(digits == ["1", "2", "3", "4", "5", "6"])
    }

    @Test func outOfRangeLanesGetNoShortcut() {
        #expect(LaneShortcut.digit(forLaneOrder: 6) == nil)
        #expect(LaneShortcut.digit(forLaneOrder: -1) == nil)
    }
}
