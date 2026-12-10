import SwiftUI

@main
struct SoundViewApp: App {
    @State private var environment = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.appEnvironment, environment)
                .preferredColorScheme(.dark)
                .task {
                    // Logging is configured in AppEnvironment.init (composition root).
                    // DEBUG: import the demo song from Fixtures/DemoSong/, when one was added.
                    await environment.seedDevelopmentLibraryIfNeeded()
                    await environment.refreshStorageStatus()
                }
        }
        #if os(macOS)
        .commands {
            MenuCommands()
        }
        #endif

        #if os(macOS)
        Settings {
            SettingsPlaceholderView(environment: environment)
        }
        #endif
    }
}

/// macOS Settings hosts the credits + privacy surface (the Demucs attribution
/// and the privacy statement live in `AboutView`).
struct SettingsPlaceholderView: View {
    @Bindable var environment: AppEnvironment

    var body: some View {
        AboutView()
            .environment(\.appEnvironment, environment)
            .frame(width: 440, height: 560)
            .task {
                await environment.refreshStorageStatus()
            }
    }
}
