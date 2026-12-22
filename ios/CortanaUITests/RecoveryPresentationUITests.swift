import XCTest

@MainActor
final class RecoveryPresentationUITests: XCTestCase {
    private let warning = "I couldn't confirm your request. If you asked me to make a change, please verify it before trying again."

    func testAcknowledgedWarningDoesNotReturnAfterRelaunchAndNewChatStillConfirms() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launchEnvironment["CORTANA_UI_OUTCOME"] = "uncertain"
        app.launch()
        XCTAssertTrue(app.buttons["new-conversation"].waitForExistence(timeout: 10))
        app.buttons["new-conversation"].tap()
        app.buttons["good-morning"].tap()
        guard app.alerts["Request not confirmed"].waitForExistence(timeout: 15) else { XCTFail("Show one contextual warning"); return }
        XCTAssertTrue(app.alerts.staticTexts[warning].exists)
        capture(app, "contextual-warning")
        app.alerts.buttons["OK"].tap()
        assertClean(app)
        app.terminate()
        app.launchArguments += ["--ui-preserve-state"]
        app.launch()
        XCTAssertTrue(app.staticTexts["continuing-conversation"].waitForExistence(timeout: 10))
        assertClean(app)
        XCTAssertFalse(app.buttons["good-morning"].isEnabled, "Acknowledgement does not authorize another send")
        capture(app, "acknowledged-relaunch")
        app.buttons["new-conversation"].tap()
        XCTAssertTrue(app.alerts["Start a new chat?"].waitForExistence(timeout: 5))
        capture(app, "outstanding-new-chat-confirmation")
        app.alerts.buttons["Cancel"].tap()
        XCTAssertFalse(app.buttons["good-morning"].isEnabled)
    }

    func testSuccessfulReplyHasNoStandaloneCompletedLabelOrStatusControls() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launch()
        XCTAssertTrue(app.buttons["new-conversation"].waitForExistence(timeout: 10))
        app.buttons["new-conversation"].tap()
        app.buttons["good-morning"].tap()
        XCTAssertTrue(app.staticTexts["This is a synthetic preview reply. No production agent was called."].waitForExistence(timeout: 15))
        XCTAssertFalse(app.staticTexts["Completed"].exists)
        assertClean(app)
        capture(app, "clean-successful-reply")
    }

    private func assertClean(_ app: XCUIApplication) {
        XCTAssertFalse(app.alerts["Request not confirmed"].exists)
        for id in ["previous-request-summary", "current-request-summary", "check-previous-status", "check-current-status", "check-creation"] {
            XCTAssertFalse(app.buttons[id].exists)
        }
        XCTAssertFalse(app.buttons["Check status"].exists)
        XCTAssertFalse(app.buttons["Check Status"].exists)
        XCTAssertFalse(app.staticTexts["execution-status"].exists)
    }
    private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }
}
