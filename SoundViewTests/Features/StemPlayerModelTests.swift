import Foundation
@testable import SoundView
import Testing

/// Seeking from the adjustable timeline and the transport, and the mix toggles.
/// The player is paused throughout, so positions are exact.
@MainActor
struct StemPlayerModelTests {
    private let song = SongPackage.samples[0]

    private func loadedPlayer() async -> (StemPlayerModel, FakeStemMixer) {
        let player = StemPlayerModel()
        let mixer = FakeStemMixer()
        await player.load(song: song, mixer: mixer, fileStore: PreviewFileStore())
        return (player, mixer)
    }

    private func position(_ player: StemPlayerModel) -> TimeInterval {
        player.clock.time(at: Date())
    }

    @Test func stepMovesByTheAccessibilityStep() async {
        let (player, _) = await loadedPlayer()
        player.seek(to: 60)
        player.step(.increment)
        #expect(position(player) == 60 + StemPlayerModel.accessibilityStep)
        player.step(.decrement)
        player.step(.decrement)
        #expect(position(player) == 60 - StemPlayerModel.accessibilityStep)
    }

    @Test func stepClampsAtBothEnds() async {
        let (player, _) = await loadedPlayer()
        player.seek(to: 2)
        player.step(.decrement)
        #expect(position(player) == 0)
        player.seek(to: song.duration - 1)
        player.step(.increment)
        #expect(position(player) == song.duration)
    }

    @Test func skipUsesTheSkipInterval() async {
        let (player, _) = await loadedPlayer()
        player.seek(to: 100)
        player.skip(by: StemPlayerModel.skipInterval)
        #expect(position(player) == 100 + StemPlayerModel.skipInterval)
    }

    @Test func muteAndSoloToggleTheLane() async throws {
        let (player, _) = await loadedPlayer()
        let id = try #require(player.lanes.first?.id)
        player.toggleMute(id: id)
        #expect(player.lanes.first?.isMuted == true)
        player.toggleSolo(id: id)
        #expect(player.lanes.first?.isSoloed == true)
        #expect(player.anySolo)
        player.toggleSolo(id: id)
        player.toggleMute(id: id)
        #expect(player.lanes.first?.isMuted == false)
        #expect(!player.anySolo)
    }
}
