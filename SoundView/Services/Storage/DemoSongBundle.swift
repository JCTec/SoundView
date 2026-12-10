import Foundation

/// Locates the optional DEBUG demo song inside the app bundle.
///
/// `scripts/embed-demo-song.sh` copies `Fixtures/DemoSong/` into the bundle as
/// `DemoSong/` on Debug builds only. The folder holds at most one audio file
/// (the song) and, optionally, a `stems/` folder of reference WAVs. Nothing is
/// committed there by default, so every lookup here can come back empty.
enum DemoSongBundle {
    static let folderName = "DemoSong"
    static let stemsFolderName = "stems"
    static let audioExtensions: Set<String> = ["mp3", "m4a", "wav", "aif", "aiff", "caf"]

    static var folderURL: URL? {
        Bundle.main.resourceURL?.appendingPathComponent(folderName, isDirectory: true)
    }

    /// The demo song's audio file, or `nil` when none was added.
    static var songURL: URL? {
        guard let folderURL,
              let contents = try? FileManager.default.contentsOfDirectory(
                  at: folderURL,
                  includingPropertiesForKeys: nil,
                  options: [.skipsHiddenFiles]
              ) else { return nil }
        return contents
            .filter { audioExtensions.contains($0.pathExtension.lowercased()) }
            .min { $0.lastPathComponent < $1.lastPathComponent }
    }

    /// Library title the song gets on import (`FileStore` uses the file name).
    static var songTitle: String? {
        songURL?.deletingPathExtension().lastPathComponent
    }

    static var stemsFolderURL: URL? {
        folderURL?.appendingPathComponent(stemsFolderName, isDirectory: true)
    }
}
