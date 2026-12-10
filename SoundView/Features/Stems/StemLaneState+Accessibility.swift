import Foundation

extension StemLaneState {
    /// VoiceOver value for the lane's waveform, e.g. "Vocals, soloed, level 80%".
    ///
    /// Mirrors `MixMatrix`: solo beats mute, and while any lane is soloed the
    /// others are silent, so the value says what the listener actually hears.
    /// VoiceOver label for the lane's volume slider, e.g. "Vocals volume".
    var volumeAccessibilityLabel: String {
        String(localized: "\(displayName) volume", comment: "VoiceOver label for a stem's volume slider")
    }

    func waveformAccessibilityValue(anySolo: Bool) -> String {
        var parts = [displayName]
        if isSoloed {
            parts.append(String(localized: "soloed", comment: "Stem lane state for VoiceOver"))
        } else if anySolo {
            parts.append(String(
                localized: "silent while another stem is soloed",
                comment: "Stem lane state for VoiceOver"
            ))
        } else if isMuted {
            parts.append(String(localized: "muted", comment: "Stem lane state for VoiceOver"))
        }
        let level = Double(volume).formatted(.percent.precision(.fractionLength(0)))
        parts.append(String(
            localized: "level \(level)",
            comment: "Stem lane volume for VoiceOver; the argument is a percentage"
        ))
        if isLowEnergy {
            parts.append(String(
                localized: "low energy",
                comment: "Stem lane flag for VoiceOver: the stem is nearly silent"
            ))
        }
        if waveform.isEmpty {
            parts.append(String(localized: "waveform loading", comment: "Stem lane state for VoiceOver"))
        }
        return parts.joined(separator: ", ")
    }
}
