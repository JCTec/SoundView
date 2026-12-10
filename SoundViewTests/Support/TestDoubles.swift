import Foundation
@testable import SoundView

/// Records every announcement instead of speaking it.
@MainActor
final class RecordingAnnouncer: AccessibilityAnnouncing {
    struct Entry: Equatable {
        let text: String
        let priority: AnnouncementPriority
    }

    private(set) var entries: [Entry] = []

    func announce(_ text: String, priority: AnnouncementPriority) {
        entries.append(Entry(text: text, priority: priority))
    }
}

/// Replays a fixed list of separation events, then finishes or throws.
struct ScriptedSeparator: StemSeparating {
    var events: [StemEvent]
    var failure: (any Error & Sendable)?

    func separate(
        packageID: String,
        mode: StemMode,
        quality: SeparationQuality
    ) -> AsyncThrowingStream<StemEvent, Error> {
        AsyncThrowingStream { continuation in
            for event in events {
                continuation.yield(event)
            }
            continuation.finish(throwing: failure)
        }
    }
}

struct ScriptedSeparatorError: Error {}

/// In-memory mixer: records seeks and gains, keeps a paused clock.
actor FakeStemMixer: StemMixing {
    private(set) var seeks: [TimeInterval] = []
    private(set) var gains: [[Float]] = []
    private var clock: PlaybackClock = .zero
    private var duration: TimeInterval = 0

    func loadStems(_ stems: [(id: String, url: URL)], duration: TimeInterval) async throws {
        self.duration = duration
        clock = .paused(at: 0, duration: duration)
    }

    func setPlaying(_ playing: Bool) async {
        let now = clock.time(at: Date())
        clock = playing
            ? .playing(from: now, duration: duration, at: Date())
            : .paused(at: now, duration: duration)
    }

    func seek(to time: TimeInterval) async {
        seeks.append(time)
        clock = clock.seeking(to: time)
    }

    func setGains(_ gains: [Float]) async {
        self.gains.append(gains)
    }

    func playbackClock() async -> PlaybackClock {
        clock
    }
}
