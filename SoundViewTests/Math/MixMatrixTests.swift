@testable import SoundView
import Testing

struct MixMatrixTests {
    @Test func muteSilencesWhenNoSolo() {
        let lanes = [
            MixMatrix.Lane(volume: 1, isMuted: true, isSoloed: false),
            MixMatrix.Lane(volume: 0.5, isMuted: false, isSoloed: false)
        ]
        let gains = MixMatrix.effectiveGains(lanes: lanes)
        #expect(gains[0] == 0)
        #expect(abs(gains[1] - 0.5) <= 0.0001)
    }

    @Test func soloOverridesOthers() {
        let lanes = [
            MixMatrix.Lane(volume: 1, isMuted: false, isSoloed: true),
            MixMatrix.Lane(volume: 1, isMuted: false, isSoloed: false),
            MixMatrix.Lane(volume: 1, isMuted: true, isSoloed: true)
        ]
        let gains = MixMatrix.effectiveGains(lanes: lanes)
        #expect(gains[0] == 1)
        #expect(gains[1] == 0)
        #expect(gains[2] == 1)
    }
}
