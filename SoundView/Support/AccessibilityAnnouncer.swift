import SwiftUI

/// How urgently assistive technology should speak an announcement.
enum AnnouncementPriority: Sendable {
    /// Queued behind current speech; may be dropped if focus moves.
    case normal
    /// Interrupts nothing, but survives a view swap or focus change. Use for
    /// outcomes the user is waiting on (separation finished or failed).
    case high
}

/// Speaks short status updates to VoiceOver users (separation start, finish,
/// failure). A protocol so ViewModels can be tested with a recording fake.
protocol AccessibilityAnnouncing: Sendable {
    @MainActor func announce(_ text: String, priority: AnnouncementPriority)
}

/// Posts announcements through SwiftUI's `AccessibilityNotification`
/// (iOS 17 / macOS 14), so the same code speaks on iPhone, iPad and Mac.
struct SystemAnnouncer: AccessibilityAnnouncing {
    @MainActor
    func announce(_ text: String, priority: AnnouncementPriority) {
        var message = AttributedString(text)
        message.accessibilitySpeechAnnouncementPriority = switch priority {
        case .normal: .default
        case .high: .high
        }
        AccessibilityNotification.Announcement(message).post()
    }
}
