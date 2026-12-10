import XCTest

/// Captures the marketing screenshots that feed `scripts/generate_marketing_assets.swift`.
///
/// Run it through fastlane, so every device in `fastlane/Snapfile` is covered
/// and the status bar is pinned to 9:41:
///
///     bundle exec fastlane screenshots      (or: make marketing-screens)
///
/// Captures land in `fastlane/screenshots/en-US/<device>-<name>.png`. Each name
/// must match an `id` in `Marketing/copy.json`; a mismatch fails the render
/// rather than quietly reusing a stale frame.
///
/// Everything runs on the in-memory preview library (`-previewLibrary`):
/// synthesized stems, no iCloud, no models. `make test-ui` and CI skip this
/// class; it is slow and a failure here is a marketing problem, not a broken
/// build. iOS only: `snapshot` can't capture macOS (see docs/SCREENSHOTS.md).
#if os(iOS)
@MainActor
final class AppStoreScreenshotUITests: XCTestCase {
    private var app: XCUIApplication!

    // The async lifecycle overrides: the synchronous ones are `nonisolated`
    // on XCTestCase and can't touch the main actor-isolated XCUIApplication.
    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app = nil
    }

    /// Launch arguments must be set before `setupSnapshot`, which *appends*
    /// fastlane's locale and `-FASTLANE_SNAPSHOT` arguments. Assigning them
    /// afterwards wipes fastlane's and the run exports nothing.
    private func launch(_ arguments: [String]) {
        app.launchArguments = arguments
        setupSnapshot(app)
        app.launch()
    }

    // MARK: - Screens

    /// `01-library`, `02-mixer`, `04-export` in one launch.
    ///
    /// The mixer frame solos Vocals (filled S, "Solo" badge, the other lanes
    /// dimmed) and skips to 1:15, so the needle sits mid-phrase rather than at 0:00.
    func testCaptureLibraryMixerAndExport() {
        launch(["-previewLibrary"])

        let library = LibraryViewRobot(app: app).waitForScreen(timeout: 30)
        captureScreenshot(named: "01-library")

        library.tapSong(id: "midnight")
        let stems = StemViewRobot(app: app).waitForScreen(timeout: 30)
        waitForLoadedWaveforms(stems)

        stems.tapSolo(laneID: "v")
        for _ in 0..<5 {
            stems.tapSkipForward()
        }
        stems.assertTimelineValue(hasPrefix: "1 minute, 15 seconds of")
        captureScreenshot(named: "02-mixer")

        stems.tapExport()
            .waitForExportSheet()
        captureScreenshot(named: "04-export")
    }

    /// `03-separating`, on its own launch. `-showcaseSeparation` holds the run
    /// at 62% with Vocals and Drums found, so the frame is the same every time.
    func testCaptureSeparating() {
        launch(["-previewLibrary", "-showcaseSeparation"])

        LibraryViewRobot(app: app)
            .waitForScreen(timeout: 30)
            .tapSong(id: "rehearsal")

        let screen = app.descendants(matching: .any)[UITestIDs.Separation.screen].firstMatch
        XCTAssertTrue(screen.waitForExistence(timeout: 20), "Separation screen never appeared")
        let found = app.staticTexts["Drums"].firstMatch
        XCTAssertTrue(found.waitForExistence(timeout: 10), "Showcase stems never appeared")
        captureScreenshot(named: "03-separating")
    }

    // MARK: - Helpers

    /// Waveforms fade in as their peak tiers load; capture only once the first
    /// and last lanes report a level instead of "waveform loading".
    private func waitForLoadedWaveforms(_ stems: StemViewRobot) {
        for laneID in ["v", "k"] {
            let wave = stems.waveform(laneID: laneID)
            XCTAssertTrue(wave.waitForExistence(timeout: 20), "Lane \(laneID) missing")
            let loaded = NSPredicate(format: "NOT (value CONTAINS %@)", "loading")
            let expectation = XCTNSPredicateExpectation(predicate: loaded, object: wave)
            XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 30), .completed, "Lane \(laneID) never loaded")
        }
    }

    /// Hands the shot to fastlane and also attaches it, so a CI `.xcresult`
    /// keeps the captures even when the snapshot export fails.
    private func captureScreenshot(named name: String) {
        snapshot(name)

        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
