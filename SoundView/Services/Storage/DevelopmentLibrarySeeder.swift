import Foundation

/// Seeds the real `FileStore` with the demo song on **DEBUG** launches.
///
/// This is **not** stem separation: it only imports the full mix, so the library,
/// package, duration and separation flows have a real track to work on. When no
/// demo song was added to `Fixtures/DemoSong/` (see `DemoSongBundle`), it does
/// nothing.
enum DevelopmentLibrarySeeder {
    /// Serializes concurrent `.task` callers (App + Library + Sidebar) so we only import once.
    private static let seedGate = SeedGate()

    /// Import the demo song once, if one is bundled and not already in the library.
    static func seedIfNeeded(using store: any FileStoreProtocol) async {
        #if DEBUG
        await seedGate.run {
            guard let url = DemoSongBundle.songURL,
                  let title = DemoSongBundle.songTitle else {
                Log.info(.lifecycle, "demo song absent; skipping seed")
                return
            }
            do {
                let songs = try await store.listSongs()
                if songs.contains(where: { $0.title.caseInsensitiveCompare(title) == .orderedSame }) {
                    return
                }
                _ = try await store.importAudio(from: url, autoSeparate: .default)
            } catch {
                // Seeding must never crash a DEBUG launch.
                Log.error(.lifecycle, "demo song seed failed", ["error": "\(error)"])
            }
        }
        #endif
    }

    private actor SeedGate {
        private var didRun = false

        func run(_ work: @Sendable () async -> Void) async {
            guard !didRun else { return }
            didRun = true
            await work()
        }
    }
}
