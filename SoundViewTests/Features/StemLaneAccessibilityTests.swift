import Foundation
@testable import SoundView
import Testing

/// `waveformAccessibilityValue` must say what the listener hears (MixMatrix rules).
/// Runs in the development language (English).
struct StemLaneAccessibilityTests {
    private func lane(
        muted: Bool = false,
        soloed: Bool = false,
        volume: Float = 0.8,
        lowEnergy: Bool = false,
        loaded: Bool = true
    ) -> StemLaneState {
        let waveform = loaded
            ? WaveformTiers(tiers: [8: Array(repeating: PeakDecimation.Peak(min: -0.5, max: 0.5), count: 8)], duration: 1)
            : .empty
        return StemLaneState(
            id: "v", name: "Vocals", index: 0, volume: volume,
            isMuted: muted, isSoloed: soloed, isLowEnergy: lowEnergy, waveform: waveform
        )
    }

    @Test func plainLaneReadsNameAndLevel() {
        #expect(lane().waveformAccessibilityValue(anySolo: false) == "Vocals, level 80%")
    }

    @Test func mutedLaneSaysMuted() {
        #expect(lane(muted: true).waveformAccessibilityValue(anySolo: false) == "Vocals, muted, level 80%")
    }

    @Test func soloBeatsMute() {
        let value = lane(muted: true, soloed: true).waveformAccessibilityValue(anySolo: true)
        #expect(value == "Vocals, soloed, level 80%")
    }

    @Test func otherLanesAreSilentDuringSolo() {
        let value = lane().waveformAccessibilityValue(anySolo: true)
        #expect(value == "Vocals, silent while another stem is soloed, level 80%")
    }

    @Test func flagsLowEnergyAndLoading() {
        let value = lane(volume: 1, lowEnergy: true, loaded: false).waveformAccessibilityValue(anySolo: false)
        #expect(value == "Vocals, level 100%, low energy, waveform loading")
    }
}
