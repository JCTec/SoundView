import Foundation
@testable import SoundView
import Testing

/// VoiceOver time strings: localized units, pluralized, whole seconds.
/// Pinned to English; the app's own strings run in the development language.
struct SpokenTimeTests {
    private let english = Locale(identifier: "en_US")

    @Test func minutesAndSeconds() {
        #expect(TimeFormatting.spokenTimecode(seconds: 80, locale: english) == "1 minute, 20 seconds")
    }

    @Test func zeroUnitsAreDropped() {
        #expect(TimeFormatting.spokenTimecode(seconds: 300, locale: english) == "5 minutes")
    }

    @Test func roundsToWholeSeconds() {
        #expect(TimeFormatting.spokenTimecode(seconds: 1.6, locale: english) == "2 seconds")
    }

    @Test func hours() {
        #expect(TimeFormatting.spokenTimecode(seconds: 3_723, locale: english) == "1 hour, 2 minutes, 3 seconds")
    }

    @Test func positionOfDuration() {
        #expect(
            TimeFormatting.spokenPosition(80, of: 300, locale: english)
                == "1 minute, 20 seconds of 5 minutes"
        )
    }
}
