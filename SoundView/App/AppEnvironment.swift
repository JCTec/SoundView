import Foundation
import SwiftUI

/// Composition root — protocol services injected via environment.
@MainActor
@Observable
final class AppEnvironment {
    let fileStore: any FileStoreProtocol
    let stemSeparator: any StemSeparating
    let modelCatalog: any ModelCataloging
    let stemMixer: StemMixer
    /// Speaks status changes (separation start / finish / failure) to VoiceOver.
    let announcer: any AccessibilityAnnouncing
    /// Human storage sentence for Settings (“SoundView in iCloud Drive”).
    private(set) var storageDisplaySentence = String(localized: "SoundView in iCloud Drive")
    private(set) var syncStatus: SyncStatus = .syncedWithiCloud

    init(
        fileStore: (any FileStoreProtocol)? = nil,
        announcer: any AccessibilityAnnouncing = SystemAnnouncer()
    ) {
        // Configure logging at the composition root (independent of scene lifecycle):
        // os_log + a retrievable file, then surface any prior unclean exit.
        Log.configure(sink: CompositeLogSink([OSLogSink(), FileLogSink()]))
        Log.recoverFromUncleanExit()
        Log.info(.lifecycle, "launch", Log.memory())
        DeviceKind.warmUp()  // capture the device idiom on the main actor (see DeviceKind)

        let store: any FileStoreProtocol
        if let fileStore {
            store = fileStore
        } else if LaunchArguments.usesPreviewLibrary {
            store = PreviewFileStore()
        } else if let production = try? FileStore() {
            store = production
        } else {
            store = PreviewFileStore(syncStatus: .onThisDevice)
        }
        self.fileStore = store
        let catalog = ModelCatalog()
        self.modelCatalog = catalog
        self.stemSeparator = LaunchArguments.showsShowcaseSeparation
            ? ShowcaseSeparator()
            : StemSeparator(fileStore: store, catalog: catalog)
        self.stemMixer = StemMixer()
        self.announcer = announcer
    }

    static let preview = AppEnvironment(fileStore: PreviewFileStore())

    func refreshStorageStatus() async {
        storageDisplaySentence = await fileStore.storageDisplaySentence()
        syncStatus = await fileStore.currentSyncStatus()
    }

    /// DEBUG only: import the demo song (if one was added) into the real FileStore.
    func seedDevelopmentLibraryIfNeeded() async {
        await DevelopmentLibrarySeeder.seedIfNeeded(using: fileStore)
    }
}

/// Environment injection. `AppEnvironment` is `@MainActor`, hence implicitly
/// `Sendable`, so the static default needs no isolation workaround.
private struct AppEnvironmentKey: EnvironmentKey {
    static let defaultValue: AppEnvironment? = nil
}

extension EnvironmentValues {
    @MainActor
    var appEnvironment: AppEnvironment {
        get { self[AppEnvironmentKey.self] ?? .preview }
        set { self[AppEnvironmentKey.self] = newValue }
    }
}
