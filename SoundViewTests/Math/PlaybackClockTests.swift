import Foundation
@testable import SoundView
import Testing

struct PlaybackClockTests {
    private let duration: TimeInterval = 300

    @Test func pausedClockHoldsPosition() {
        let clock = PlaybackClock.paused(at: 42, duration: duration)
        #expect(!clock.isPlaying)
        #expect(abs(clock.time(at: Date()) - 42) <= 0.0001)
        #expect(abs(clock.time(at: Date().addingTimeInterval(100)) - 42) <= 0.0001)
    }

    @Test func playingClockExtrapolates() {
        let start = Date()
        let clock = PlaybackClock.playing(from: 10, duration: duration, at: start)
        #expect(clock.isPlaying)
        #expect(abs(clock.time(at: start.addingTimeInterval(5)) - 15) <= 0.0001)
        #expect(abs(clock.time(at: start.addingTimeInterval(0.016)) - 10.016) <= 0.0001)
    }

    @Test func clockClampsToDuration() {
        let start = Date()
        let clock = PlaybackClock.playing(from: 295, duration: duration, at: start)
        #expect(abs(clock.time(at: start.addingTimeInterval(60)) - duration) <= 0.0001)
        #expect(clock.hasEnded(at: start.addingTimeInterval(60)))
        #expect(!clock.hasEnded(at: start))
    }

    @Test func clockClampsNegativeAnchors() {
        let clock = PlaybackClock.paused(at: -5, duration: duration)
        #expect(abs(clock.time(at: Date())) <= 0.0001)
    }

    @Test func seekingPreservesTransportState() {
        let playing = PlaybackClock.playing(from: 10, duration: duration)
        #expect(playing.seeking(to: 50).isPlaying)

        let paused = PlaybackClock.paused(at: 10, duration: duration)
        let sought = paused.seeking(to: 50)
        #expect(!sought.isPlaying)
        #expect(abs(sought.time(at: Date()) - 50) <= 0.0001)
    }

    @Test func zeroDurationNeverEnds() {
        let clock = PlaybackClock.zero
        #expect(!clock.hasEnded(at: Date()))
        #expect(abs(clock.time(at: Date())) <= 0.0001)
    }
}
