import Foundation
@testable import SoundView
import Testing

/// VoiceOver users hear when separation starts, finishes and fails.
/// Runs in the development language (English).
@MainActor
struct SeparationAnnouncementTests {
    private let song = SongPackage.samples[0]

    private func makeViewModel(
        _ separator: ScriptedSeparator,
        announcer: RecordingAnnouncer
    ) -> SeparationView.ViewModel {
        let viewModel = SeparationView.ViewModel(song: song, mode: .four)
        viewModel.bind(separator: separator, catalog: nil, announcer: announcer)
        return viewModel
    }

    private let stems = [
        StemDescriptor(id: "v", name: "Vocals", index: 0),
        StemDescriptor(id: "d", name: "Drums", index: 1),
        StemDescriptor(id: "b", name: "Bass", index: 2),
        StemDescriptor(id: "o", name: "Other", index: 3),
    ]

    @Test func announcesStartThenCompletionOnce() async {
        let announcer = RecordingAnnouncer()
        let separator = ScriptedSeparator(events: [.progress(0.5, eta: nil), .finished(stems)])
        await makeViewModel(separator, announcer: announcer).startSeparation()

        #expect(announcer.entries == [
            .init(text: "Separating into 4 stems.", priority: .normal),
            .init(text: "Separation finished. 4 stems ready.", priority: .high),
        ])
    }

    @Test func announcesFailureWithReason() async {
        let announcer = RecordingAnnouncer()
        let separator = ScriptedSeparator(events: [.progress(0.2, eta: nil)], failure: ScriptedSeparatorError())
        let viewModel = makeViewModel(separator, announcer: announcer)
        await viewModel.startSeparation()

        #expect(viewModel.errorMessage != nil)
        #expect(announcer.entries.last == .init(
            text: "Separation failed. Separation couldn’t finish. Try again.",
            priority: .high
        ))
    }

    @Test func cancellationIsSilentAfterStart() async {
        let announcer = RecordingAnnouncer()
        let separator = ScriptedSeparator(events: [], failure: CancellationError())
        await makeViewModel(separator, announcer: announcer).startSeparation()

        #expect(announcer.entries == [.init(text: "Separating into 4 stems.", priority: .normal)])
    }
}
