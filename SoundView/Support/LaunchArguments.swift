import Foundation

/// Launch arguments the app understands. UI tests and screenshot runs set them.
enum LaunchArguments {
    /// Sample packages in memory (`PreviewFileStore`) instead of the real library.
    static var usesPreviewLibrary: Bool { has("-previewLibrary") }

    /// Marketing screenshots: separation holds at 62% with two stems found
    /// (`ShowcaseSeparator`), so the capture is stable.
    static var showsShowcaseSeparation: Bool { has("-showcaseSeparation") }

    /// DEBUG: show `DesignSystemCatalog` as the root (screenshot review).
    static var showsDesignCatalog: Bool { has("-designCatalog") }

    /// `-openSong <id>`: start with that song selected in the desk (screenshots).
    static var initialSongID: String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-openSong"), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }

    /// DEBUG badges describe the real build's engine; on sample data they're noise.
    static var showsDebugBadges: Bool { !usesPreviewLibrary }

    private static func has(_ argument: String) -> Bool {
        ProcessInfo.processInfo.arguments.contains(argument)
    }
}
