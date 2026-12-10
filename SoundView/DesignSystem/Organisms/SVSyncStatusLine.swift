import SwiftUI

/// Human sentence for iCloud / local state — never a filesystem path.
struct SVSyncStatusLine: View {
    let status: SyncStatus

    var body: some View {
        Text(status.sentence)
            .svCaption()
            .accessibilityLabel(status.sentence)
            .accessibilityIdentifier(A11yID.Library.syncStatus)
    }
}

enum SyncStatus: Equatable, Sendable {
    case syncedWithiCloud
    case uploading
    case offline
    /// Local-only library (iCloud unavailable). Platform-specific copy.
    case onThisDevice
    case separating(progress: Double)

    var sentence: String {
        switch self {
        case .syncedWithiCloud:
            return String(localized: "Synced with iCloud")
        case .uploading:
            return String(localized: "Uploading to iCloud…")
        case .offline:
            return String(localized: "Changes will sync when you're back online")
        case .onThisDevice:
            // Device-aware: "On this iPhone / iPad / Mac" — never wrong on iPad.
            return DeviceKind.localStorageSentence
        case .separating(let progress):
            let percent = progress.formatted(.percent.precision(.fractionLength(0)))
            return String(
                localized: "Separating · \(percent)",
                comment: "Library row status; the argument is a percentage"
            )
        }
    }
}

#Preview {
    VStack(alignment: .leading) {
        SVSyncStatusLine(status: .syncedWithiCloud)
        SVSyncStatusLine(status: .separating(progress: 0.4))
    }
    .padding()
    .background(Color.sv.canvas)
}
