import Foundation
@testable import SoundView
import Testing

struct PeakTierMathTests {
    @Test func requiredBucketsGrowsWithZoom() {
        // 300s song, 900pt wave, 3pt bars → 300 bars on screen.
        let zoomedOut = PeakTierMath.requiredBuckets(
            visibleDuration: 300, mediaDuration: 300, width: 900, barStep: 3
        )
        let zoomedIn = PeakTierMath.requiredBuckets(
            visibleDuration: 12, mediaDuration: 300, width: 900, barStep: 3
        )
        #expect(zoomedOut == 300)
        #expect(zoomedIn == 7_500)
        #expect(zoomedIn > zoomedOut)
    }

    @Test func bestTierPicksSmallestSufficient() {
        let tiers = PeakTierMath.standardTiers
        #expect(PeakTierMath.bestTier(available: tiers, required: 300) == 2_048)
        #expect(PeakTierMath.bestTier(available: tiers, required: 200) == 256)
        #expect(PeakTierMath.bestTier(available: tiers, required: 7_500) == 16_384)
    }

    @Test func bestTierFallsBackToFinest() {
        #expect(PeakTierMath.bestTier(available: PeakTierMath.standardTiers, required: 100_000) == 16_384)
        #expect(PeakTierMath.bestTier(available: [], required: 10) == nil)
    }

    @Test func degenerateInputsAreSafe() {
        #expect(
            PeakTierMath.requiredBuckets(visibleDuration: 0, mediaDuration: 300, width: 900, barStep: 3)
                == 1
        )
        #expect(
            PeakTierMath.requiredBuckets(visibleDuration: 12, mediaDuration: 0, width: 900, barStep: 3)
                == 1
        )
    }

    @Test func waveformTiersSelectionRoundTrip() {
        let coarse = [PeakDecimation.Peak(min: -0.5, max: 0.5)]
        let fine = Array(repeating: PeakDecimation.Peak(min: -0.9, max: 0.9), count: 2_048)
        let tiers = WaveformTiers(tiers: [256: coarse, 2_048: fine], duration: 300)
        #expect(tiers.peaks(required: 10).count == coarse.count)
        #expect(tiers.peaks(required: 1_000).count == fine.count)
    }

    @Test func durationScaledTiersCoverMaxZoom() {
        // 5-minute song: finest tier must out-resolve the deepest zoom
        // (2s window across a 2000pt Mac canvas = ~333 columns/second).
        let duration: TimeInterval = 300
        let finest = PeakDecimation.bucketCount(
            forDuration: duration,
            peaksPerSecond: WaveformTiers.peaksPerSecondTiers.max() ?? 0
        )
        let required = PeakTierMath.requiredBuckets(
            visibleDuration: 2, mediaDuration: duration, width: 2_000, barStep: 3
        )
        #expect(finest >= required)
    }
}
