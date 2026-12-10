import SwiftUI

/// Opens the export sheet of the stem screen in the key window. Wraps the
/// view's own `requestExport` so the menu bar can trigger it.
struct StemExportAction {
    let run: @MainActor () -> Void

    @MainActor
    func callAsFunction() {
        run()
    }
}

/// What the Mac menu bar acts on: the stem screen in the key window publishes
/// its player and export action with `focusedSceneValue`, and `MenuCommands`
/// reads them with `@FocusedValue`. Nil when no song is open, which disables
/// the Playback and Stems menus.
extension FocusedValues {
    @Entry var stemPlayer: StemPlayerModel?
    @Entry var stemExport: StemExportAction?
}

/// Keyboard digits for per-lane mute (⌥n) and solo (⌥⇧n) on the Mac.
enum LaneShortcut {
    /// Lanes that get a shortcut: one per stem in the largest split.
    static let count = 6

    /// The digit for the lane at `order` (0-based, display order), or nil past six.
    static func digit(forLaneOrder order: Int) -> Character? {
        guard (0..<count).contains(order) else { return nil }
        return Character(String(order + 1))
    }
}
