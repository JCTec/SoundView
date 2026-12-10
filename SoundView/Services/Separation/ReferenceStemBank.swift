import Foundation

/// Optional precomputed Demucs stems for the DEBUG demo song.
///
/// If `Fixtures/DemoSong/stems/` holds the six `htdemucs_6s` WAVs (vocals, drums,
/// bass, guitar, piano, other), a Debug build without the Core ML models can
/// still demo separation on that one song. See `ReferenceDemucsBackend`.
enum ReferenceStemBank {
    static let sixKeys = ["vocals", "drums", "bass", "guitar", "piano", "other"]

    /// Whether all six reference stems are in the bundle.
    static var isPackAvailable: Bool {
        sixKeys.allSatisfy { stemURL(key: $0) != nil }
    }

    static func stemURL(key: String) -> URL? {
        guard let folder = DemoSongBundle.stemsFolderURL else { return nil }
        let url = folder.appendingPathComponent("\(key).wav")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// Reference stems belong to the demo song only.
    static func matchesDemoSong(title: String) -> Bool {
        guard let demoTitle = DemoSongBundle.songTitle else { return false }
        return title.caseInsensitiveCompare(demoTitle) == .orderedSame
    }
}
