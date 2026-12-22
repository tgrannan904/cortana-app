import XCTest

@MainActor
final class UIRefinementUITests: XCTestCase {
    func testUncertainWarningAcknowledgementKeepsNewChatConfirmation() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launchEnvironment["CORTANA_UI_OUTCOME"] = "uncertain"
        app.launch()
        XCTAssertTrue(app.buttons["new-conversation"].waitForExistence(timeout: 10))
        app.buttons["new-conversation"].tap()
        app.buttons["good-morning"].tap()
        XCTAssertTrue(app.alerts["Request not confirmed"].waitForExistence(timeout: 15))
        app.alerts.buttons["OK"].tap()
        XCTAssertFalse(app.buttons["previous-request-summary"].exists)
        app.buttons["new-conversation"].tap()
        XCTAssertTrue(app.alerts["Start a new chat?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Cancel"].tap()
        XCTAssertFalse(app.buttons["good-morning"].isEnabled)
    }

    func testGreetingAndContinuationAfterRelaunchAndFirstSubmission() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launch()
        XCTAssertTrue(app.staticTexts["empty-greeting"].waitForExistence(timeout: 10))
        let hour = Calendar.current.component(.hour, from: Date())
        let period = (5..<12).contains(hour) ? "morning" : (12..<17).contains(hour) ? "afternoon" : "evening"
        XCTAssertEqual(app.staticTexts["empty-greeting"].label, "Good \(period), Travis.")
        XCTAssertTrue(app.staticTexts["How can I help?"].exists)
        capture(app, "personalized-greeting")
        app.buttons["new-conversation"].tap()
        app.terminate()
        app.launchArguments += ["--ui-preserve-state"]
        app.launch()
        XCTAssertTrue(app.staticTexts["continuing-conversation"].waitForExistence(timeout: 10))
        capture(app, "continuing-before-send")
        app.buttons["good-morning"].tap()
        XCTAssertTrue(app.staticTexts["Good morning"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["continuing-conversation"].exists)
        capture(app, "continuing-after-send")
    }
    func testUnacknowledgedRestoredRequestWarnsWithoutManagementControls() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launchEnvironment["CORTANA_UI_OUTCOME"] = "uncertain"
        app.launch()
        XCTAssertTrue(app.buttons["new-conversation"].waitForExistence(timeout: 10))
        app.buttons["new-conversation"].tap()
        app.buttons["good-morning"].tap()
        XCTAssertTrue(app.staticTexts["Good morning"].waitForExistence(timeout: 5))
        app.terminate()
        app.launchArguments += ["--ui-preserve-state"]
        app.launch()
        XCTAssertTrue(app.alerts["Request not confirmed"].waitForExistence(timeout: 10))
        app.alerts.buttons["OK"].tap()
        XCTAssertFalse(app.buttons["current-request-summary"].exists)
        XCTAssertFalse(app.buttons["good-morning"].isEnabled)
        app.buttons["new-conversation"].tap()
        XCTAssertTrue(app.alerts["Start a new chat?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Cancel"].tap()
    }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }
}
