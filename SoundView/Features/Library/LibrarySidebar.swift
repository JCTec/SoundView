import SwiftUI
import UniformTypeIdentifiers

/// Regular/large library sidebar — songs + open-song stem jump list (no reorder).
struct LibrarySidebar: View {
    @Environment(\.appEnvironment) private var environment
    @Binding var selectedSongID: String?
    @Binding var selectedStemID: String?
    @State private var viewModel: LibraryView.ViewModel
    @State private var showRecorderSlideOver = false
    @State private var showImporter = false
    @State private var stemMode: StemMode = .default
    /// Song awaiting confirmation after the Delete key (a stray keypress
    /// shouldn't delete a song outright).
    @State private var pendingDelete: SongPackage?

    init(
        selectedSongID: Binding<String?>,
        selectedStemID: Binding<String?>,
        fileStore: (any FileStoreProtocol)? = nil
    ) {
        _selectedSongID = selectedSongID
        _selectedStemID = selectedStemID
        _viewModel = State(initialValue: LibraryView.ViewModel(fileStore: fileStore ?? PreviewFileStore()))
    }

    var body: some View {
        List(selection: $selectedSongID) {
            Section {
                SVSyncStatusLine(status: viewModel.syncStatus)
                #if DEBUG
                if LaunchArguments.showsDebugBadges {
                    SVDebugBadge(label: ModelCatalog.debugStatusLine)
                }
                #endif
            }

            Section("Songs") {
                ForEach(viewModel.songs) { song in
                    songRow(song)
                        .tag(song.id)
                        .accessibilityIdentifier(A11yID.Library.row(song.id))
                        .contextMenu {
                            Button(role: .destructive) {
                                delete(songID: song.id)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                        // Reachable without a context menu (VoiceOver Actions rotor).
                        .accessibilityAction(named: Text("Delete")) {
                            delete(songID: song.id)
                        }
                }
            }

            if let open = openSong, open.isSeparated {
                Section("Stems") {
                    ForEach(open.stems) { stem in
                        Button {
                            selectedStemID = stem.id
                        } label: {
                            Label(StemCatalog.localizedName(stem.name), systemImage: "waveform")
                        }
                        .accessibilityIdentifier(A11yID.Library.stemJump(stem.id))
                    }
                }
            }
        }
        #if os(macOS)
        // Keyboard: select a song, press Delete (Edit ▸ Delete).
        .onDeleteCommand {
            pendingDelete = viewModel.songs.first { $0.id == selectedSongID }
        }
        .confirmationDialog(
            Text("Delete “\(pendingDelete?.title ?? "")”?", comment: "Confirm deleting a song from the library"),
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            presenting: pendingDelete
        ) { song in
            Button("Delete", role: .destructive) { delete(songID: song.id) }
        }
        #endif
        .navigationTitle("Library")
        .accessibilityIdentifier(A11yID.Library.sidebar)
        .safeAreaInset(edge: .bottom) {
            SVAdaptiveStack(spacing: SVSpacing.sm) {
                SVCapsuleButton(
                    title: "Import",
                    systemImage: "square.and.arrow.down",
                    accessibilityID: A11yID.Library.importButton,
                    action: { showImporter = true }
                )

                SVCapsuleButton(
                    title: "Record",
                    systemImage: "mic.fill",
                    style: .secondary,
                    accessibilityID: A11yID.Library.recordButton,
                    action: { showRecorderSlideOver = true }
                )
            }
            .padding()
            .background(Color.sv.canvas.opacity(0.95))
        }
        .task {
            viewModel.updateStore(environment.fileStore)
            await environment.seedDevelopmentLibraryIfNeeded()
            await environment.refreshStorageStatus()
            await viewModel.load()
            if selectedSongID == nil {
                selectedSongID = viewModel.songs.first?.id
            }
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.audio],
            allowsMultipleSelection: false
        ) { result in
            Task {
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    if let package = await viewModel.importAudio(from: url, mode: stemMode) {
                        selectedSongID = package.id
                    }
                case .failure(let error):
                    viewModel.reportError(error.localizedDescription)
                }
            }
        }
        #if os(iOS)
        .sheet(isPresented: $showRecorderSlideOver) {
            // Slide-over style presentation so library remains in the split context.
            RecorderView()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        #else
        .sheet(isPresented: $showRecorderSlideOver) {
            RecorderView()
                .frame(minWidth: 400, minHeight: 480)
        }
        #endif
    }

    private func delete(songID: String) {
        Task {
            await viewModel.deleteSong(id: songID)
            if selectedSongID == songID {
                selectedSongID = viewModel.songs.first?.id
            }
        }
    }

    private var openSong: SongPackage? {
        viewModel.songs.first { $0.id == selectedSongID }
    }

    /// One column at accessibility sizes, so long titles wrap by word.
    private func songRow(_ song: SongPackage) -> some View {
        SVAdaptiveStack(spacing: SVSpacing.sm, columnAlignment: .leading) {
            VStack(alignment: .leading, spacing: 2) {
                Text(song.title)
                    .svHeadline()
                // Amendment A2: loading copy only while genuinely separating —
                // a separated song never shows progress remnants.
                if let progress = song.separationProgress, !song.isSeparated {
                    Text(SyncStatus.separating(progress: progress).sentence)
                        .svCaption()
                } else {
                    Text(song.relativeDayLabel)
                        .svCaption()
                }
            }
            Spacer(minLength: 0)
            if let count = song.stemCount {
                SVStemBadge(count: count)
            } else {
                Text(song.formatLabel)
                    .svCaption()
            }
        }
    }
}

#Preview {
    NavigationSplitView {
        LibrarySidebar(selectedSongID: .constant("midnight"), selectedStemID: .constant(nil))
    } detail: {
        Text("Desk")
            .foregroundStyle(Color.sv.textPrimary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.sv.canvas)
    }
}
