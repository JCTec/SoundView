import XCTest

/// Captures key UI states for design review. Writes PNGs under
/// `/tmp/soundview-shots/`; copy the numbered ones into `docs/screenshots/`
/// (see its README). Each test skips on destinations it doesn't target.
@MainActor
final class ScreenshotReviewTests: XCTestCase {
    private let outputDir = URL(fileURLWithPath: "/tmp/soundview-shots", isDirectory: true)

    override func setUpWithError() throws {
        continueAfterFailure = true
        try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)
    }

    /// iPhone: library, stem view, separation, recorder.
    func testCaptureCompactReviewScreens() throws {
        #if os(iOS)
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "Run on an iPhone simulator")
        #else
        throw XCTSkip("Run on an iPhone simulator")
        #endif
        let app = XCUIApplication()
        app.launchArguments += ["-previewLibrary"]
        app.launch()

        // Library with sample packages
        XCTAssertTrue(
            app.descendants(matching: .any)[A11yMirror.Library.screen].waitForExistence(timeout: 12)
        )
        saveScreenshot(named: "03-iphone-library-preview")

        // Stem desk / stacked lanes for separated song
        let midnight = app.descendants(matching: .any)[A11yMirror.Library.row("midnight")]
        XCTAssertTrue(midnight.waitForExistence(timeout: 5), "Midnight row should exist")
        midnight.tap()
        XCTAssertTrue(
            app.descendants(matching: .any)[A11yMirror.Stem.screen].waitForExistence(timeout: 8)
        )
        waitForLoadedWaveform(in: app)
        saveScreenshot(named: "04-iphone-stem-view")

        // Back to library
        app.navigationBars.buttons.element(boundBy: 0).tap()
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))

        // Separation screen for unseparated song
        let rehearsal = app.descendants(matching: .any)[A11yMirror.Library.row("rehearsal")]
        XCTAssertTrue(rehearsal.waitForExistence(timeout: 5), "Rehearsal row should exist")
        rehearsal.tap()
        XCTAssertTrue(
            app.descendants(matching: .any)[A11yMirror.Separation.screen].waitForExistence(timeout: 8)
        )
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
        saveScreenshot(named: "05-iphone-separation")

        // Back then open recorder sheet
        app.navigationBars.buttons.element(boundBy: 0).tap()
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))

        let record = app.descendants(matching: .any)[A11yMirror.Library.recordButton]
        if record.waitForExistence(timeout: 3) {
            record.tap()
        } else {
            app.buttons["Record"].firstMatch.tap()
        }
        XCTAssertTrue(
            app.descendants(matching: .any)[A11yMirror.Recorder.screen].waitForExistence(timeout: 8)
        )
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        saveScreenshot(named: "06-iphone-recorder")
    }

    /// iPad stem desk: library sidebar + every lane of the separated sample.
    func testCaptureDeskReviewScreens() throws {
        #if os(iOS)
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Run on an iPad simulator")
        #endif
        let app = launchPreviewLibrary()
        let desk = app.descendants(matching: .any)[A11yMirror.Root.splitDesk]
        XCTAssertTrue(desk.waitForExistence(timeout: 12), "Split desk should appear on iPad")

        openMidnightAndWaitForLanes(in: app)
        saveScreenshot(named: "07-ipad-desk-stems")
    }

    /// The same desk in a Mac window (native macOS destination).
    func testCaptureMacWindow() throws {
        #if !os(macOS)
        throw XCTSkip("Run on the macOS destination")
        #else
        let app = launchPreviewLibrary()
        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 12), "Main window should appear")
        openMidnightAndWaitForLanes(in: app)
        saveScreenshot(named: "08-mac-window", of: window)
        #endif
    }

    /// Design-system catalog at the largest Dynamic Type size (AX5), one shot
    /// per screenful. For review only: written to the output dir, not to docs.
    func testCaptureCatalogAtLargestDynamicType() throws {
        #if os(macOS)
        throw XCTSkip("Dynamic Type sizes are an iOS setting")
        #else
        let app = XCUIApplication()
        app.launchArguments += [
            "-designCatalog",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"
        ]
        app.launch()
        let catalog = app.descendants(matching: .any)[A11yMirror.Root.designCatalog]
        XCTAssertTrue(catalog.waitForExistence(timeout: 12), "Catalog should appear")
        for page in 1...6 {
            RunLoop.current.run(until: Date().addingTimeInterval(0.6))
            saveScreenshot(named: "catalog-ax5-\(page)")
            // Drag along the left margin so the gesture never lands on a slider.
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.8))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.25))
            from.press(forDuration: 0.05, thenDragTo: to)
        }
        #endif
    }

    // MARK: - Helpers

    private func launchPreviewLibrary() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-previewLibrary"]
        app.launch()
        return app
    }

    /// Select the separated sample in the sidebar and wait until a lane's
    /// waveform is on screen, so the shot never catches an empty detail pane.
    private func openMidnightAndWaitForLanes(in app: XCUIApplication) {
        let midnight = app.descendants(matching: .any)[A11yMirror.Library.row("midnight")].firstMatch
        XCTAssertTrue(midnight.waitForExistence(timeout: 8), "Midnight row should exist")
        midnight.tap()
        waitForLoadedWaveform(in: app)
    }

    /// A lane's VoiceOver value says "waveform loading" until its peaks land.
    private func waitForLoadedWaveform(in app: XCUIApplication) {
        let lane = app.descendants(matching: .any)[A11yMirror.Stem.laneWave("v")].firstMatch
        XCTAssertTrue(lane.waitForExistence(timeout: 8), "Vocals lane should appear")
        let loaded = NSPredicate(format: "NOT (value CONTAINS 'loading')")
        let wait = XCTNSPredicateExpectation(predicate: loaded, object: lane)
        XCTAssertEqual(XCTWaiter().wait(for: [wait], timeout: 30), .completed, "Waveform never loaded")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
    }

    private func saveScreenshot(named name: String, of element: XCUIElement? = nil) {
        let shot = element?.screenshot() ?? XCUIScreen.main.screenshot()
        let url = outputDir.appendingPathComponent("\(name).png")
        do {
            try shot.pngRepresentation.write(to: url)
            let attachment = XCTAttachment(screenshot: shot)
            attachment.name = name
            attachment.lifetime = .keepAlways
            add(attachment)
        } catch {
            XCTFail("Could not write screenshot \(name): \(error)")
        }
    }
}

/// Mirror of app `A11yID` strings (UI tests cannot import app internals reliably).
private enum A11yMirror {
    enum Root {
        static let compactStack = "root.compactStack"
        static let splitDesk = "root.splitDesk"
        static let designCatalog = "root.designCatalog"
    }

    enum Library {
        static let screen = "library.screen"
        static let recordButton = "library.record"
        static func row(_ id: String) -> String { "library.row.\(id)" }
    }

    enum Separation {
        static let screen = "separation.screen"
    }

    enum Stem {
        static let screen = "stem.screen"
        static func laneWave(_ id: String) -> String { "stem.laneWave.\(id)" }
    }

    enum Recorder {
        static let screen = "recorder.screen"
    }
}
