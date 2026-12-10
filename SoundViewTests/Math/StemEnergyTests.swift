@testable import SoundView
import Testing

struct StemEnergyTests {
    @Test func silenceIsLowEnergy() {
        let loud = [Float](repeating: 0.5, count: 1_024)
        let quiet = [Float](repeating: 0, count: 1_024)
        let scores = StemEnergy.score(stems: [loud, quiet])
        #expect(!scores[0].isLowEnergy)
        #expect(scores[1].isLowEnergy)
        #expect(abs(scores[0].relative - 1) <= 0.001)
    }
}
