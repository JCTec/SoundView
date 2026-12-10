import XCTest

/// Stem lanes on the preview library (`-previewLibrary`: sample packages, no disk).
/// "midnight" is the separated sample; its lanes are v, d, b, g, k.
final class StemViewUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-previewLibrary"]
        app.launch()
    }

    func testWaveformAccessibilityValueTracksMuteAndSolo() {
        LibraryViewRobot(app: app)
            .waitForScreen()
            .tapSong(id: "midnight")

        StemViewRobot(app: app)
            .waitForScreen()
            .assertWaveformValue(laneID: "v", contains: ["Vocals", "level"])
            .tapMute(laneID: "v")
            .assertWaveformValue(laneID: "v", contains: ["Vocals", "muted"])
            .tapMute(laneID: "v")
            .tapSolo(laneID: "d")
            .assertWaveformValue(laneID: "d", contains: ["Drums", "soloed"])
            .assertWaveformValue(laneID: "v", contains: ["Vocals", "silent while another stem is soloed"])
    }
}
