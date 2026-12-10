import SwiftUI

/// Menu bar (macOS). Acts on the stem screen in the key window through focused
/// values (`StemFocusedValues.swift`); with no song open, the items disable.
///
/// Keyboard map (docs/ACCESSIBILITY.md): Space play/pause, ⌘← / ⌘→ skip 15 s,
/// ⌘E export, ⌥1…⌥6 mute lane n, ⌥⇧1…⌥⇧6 solo lane n.
struct MenuCommands: Commands {
    @FocusedValue(\.stemPlayer) private var player
    @FocusedValue(\.stemExport) private var export

    var body: some Commands {
        CommandMenu("Playback") {
            Button("Play/Pause") { player?.togglePlay() }
                .keyboardShortcut(.space, modifiers: [])
                .disabled(player == nil)
            Button("Skip Back 15s") { player?.skip(by: -StemPlayerModel.skipInterval) }
                .keyboardShortcut(.leftArrow, modifiers: .command)
                .disabled(player == nil)
            Button("Skip Forward 15s") { player?.skip(by: StemPlayerModel.skipInterval) }
                .keyboardShortcut(.rightArrow, modifiers: .command)
                .disabled(player == nil)
        }
        CommandMenu("Stems") {
            Button("Export…") { export?() }
                .keyboardShortcut("e", modifiers: .command)
                .disabled(export == nil)
            if let player {
                Divider()
                LaneToggles(player: player, kind: .mute)
                Divider()
                LaneToggles(player: player, kind: .solo)
            }
        }
    }
}

/// One checkmark toggle per lane ("Mute Vocals ⌥1"), in lane display order.
private struct LaneToggles: View {
    enum Kind {
        case mute
        case solo
    }

    let player: StemPlayerModel
    let kind: Kind

    var body: some View {
        ForEach(player.lanes.prefix(LaneShortcut.count).indices, id: \.self) { order in
            let lane = player.lanes[order]
            if let digit = LaneShortcut.digit(forLaneOrder: order) {
                Toggle(isOn: binding(for: lane)) { Text(verbatim: title(for: lane)) }
                    .keyboardShortcut(KeyEquivalent(digit), modifiers: modifiers)
            }
        }
    }

    private var modifiers: EventModifiers {
        kind == .mute ? .option : [.option, .shift]
    }

    private func title(for lane: StemLaneState) -> String {
        switch kind {
        case .mute: String(localized: "Mute \(lane.displayName)", comment: "VoiceOver label: mute button for a stem")
        case .solo: String(localized: "Solo \(lane.displayName)", comment: "VoiceOver label: solo button for a stem")
        }
    }

    private func binding(for lane: StemLaneState) -> Binding<Bool> {
        Binding(
            get: { kind == .mute ? lane.isMuted : lane.isSoloed },
            set: { _ in
                switch kind {
                case .mute: player.toggleMute(id: lane.id)
                case .solo: player.toggleSolo(id: lane.id)
                }
            }
        )
    }
}
