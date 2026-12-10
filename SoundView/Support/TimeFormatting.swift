import Foundation

/// Pure timecode formatting — no `DateFormatter` in hot paths.
enum TimeFormatting {
    static func timecode(seconds: TimeInterval, showMillis: Bool = false) -> String {
        let total = max(0, seconds)
        let hours = Int(total) / 3_600
        let minutes = (Int(total) % 3_600) / 60
        let secs = Int(total) % 60
        let millis = Int((total.truncatingRemainder(dividingBy: 1)) * 10)

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        if showMillis {
            return String(format: "%d:%02d.%d", minutes, secs, millis)
        }
        return String(format: "%d:%02d", minutes, secs)
    }

    /// Spoken duration for VoiceOver, e.g. "1 minute, 20 seconds" (localized,
    /// pluralized, zero units dropped). Rounds to whole seconds: tenths aren't
    /// useful to hear.
    static func spokenTimecode(seconds: TimeInterval, locale: Locale = .autoupdatingCurrent) -> String {
        let whole = Int64(max(0, seconds.rounded()))
        return Duration.seconds(whole).formatted(
            .units(allowed: [.hours, .minutes, .seconds], width: .wide).locale(locale)
        )
    }

    /// Spoken playback position, e.g. "1 minute, 20 seconds of 5 minutes".
    static func spokenPosition(
        _ position: TimeInterval,
        of duration: TimeInterval,
        locale: Locale = .autoupdatingCurrent
    ) -> String {
        let here = spokenTimecode(seconds: position, locale: locale)
        let total = spokenTimecode(seconds: duration, locale: locale)
        return String(
            localized: "\(here) of \(total)",
            comment: "VoiceOver value for the playback position: elapsed time, then song length"
        )
    }
}
