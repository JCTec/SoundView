#if canImport(UIKit)
import UIKit
#endif
import Foundation
import os

/// Human device word for storage sentences ("On this iPhone / iPad / Mac").
/// The only sanctioned UIKit import outside nothing — a leaf lookup, no UI.
///
/// `UIDevice.current` is main-actor-isolated in recent SDKs (reading it off the
/// main actor is a Swift 6 error), but the idiom is constant per run and is needed
/// by nonisolated, `Sendable` UI-copy (`SyncStatus.sentence`, `StorageRoot`). So we
/// capture it once on the main actor at launch (`warmUp`) and let those callers
/// read the cache synchronously.
enum DeviceKind {
    // Written by `warmUp()` on the main actor at launch, read from nonisolated
    // UI-copy thereafter; the lock makes that cross-thread read safe. The default
    // is correct on macOS and a safe placeholder on iOS until `warmUp()` runs
    // (before any UI appears).
    #if os(macOS)
    private static let cached = OSAllocatedUnfairLock(initialState: "Mac")
    #else
    private static let cached = OSAllocatedUnfairLock(initialState: "iPhone")
    #endif

    /// Capture the device idiom on the main actor. Call once at app launch.
    @MainActor static func warmUp() {
        #if canImport(UIKit) && !os(macOS)
        let word = switch UIDevice.current.userInterfaceIdiom {
        case .pad: "iPad"
        case .mac: "Mac"
        default: "iPhone"
        }
        cached.withLock { $0 = word }
        #endif
    }

    static var deviceWord: String { cached.withLock { $0 } }

    static var localStorageSentence: String { "On this \(deviceWord)" }
}
