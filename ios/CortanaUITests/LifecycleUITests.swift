import XCTest

@MainActor
final class LifecycleUITests: XCTestCase {
    func testTerminationRelaunchHasEmptyDisplayAndContinuingIndicator() {
        let app = launch()
        start(app)
        send(app, "Synthetic relaunch content")
        XCTAssertTrue(app.staticTexts["This is a synthetic preview reply. No production agent was called."].waitForExistence(timeout: 15))
        app.terminate()
        app.launchArguments += ["--ui-preserve-state"]
        app.launch()
        XCTAssertTrue(app.staticTexts["continuing-conversation"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Synthetic relaunch content"].exists)
        XCTAssertFalse(app.staticTexts["execution-status"].exists)
        capture(app, "continuing-empty")
    }

    func testOrdinaryBackgroundRetainsRAMMessages() {
        let app = launch()
        start(app)
        send(app, "Synthetic foreground content")
        XCTAssertTrue(app.staticTexts["Synthetic foreground content"].waitForExistence(timeout: 5))
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.staticTexts["Synthetic foreground content"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["continuing-conversation"].exists)
    }

    func testUnavailableSessionDisclosedAndReplacementRequiresConfirmation() {
        let app = launch()
        start(app)
        app.terminate()
        app.launchArguments += ["--ui-preserve-state"]
        app.launchEnvironment["CORTANA_UI_UNAVAILABLE"] = "1"
        app.launch()
        XCTAssertTrue(app.staticTexts["conversation-unavailable"].waitForExistence(timeout: 10))
        capture(app, "session-unavailable")
        app.buttons["new-conversation"].tap()
        XCTAssertTrue(app.alerts["Start a new chat?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(app.staticTexts["conversation-unavailable"].exists)
        XCTAssertFalse(app.buttons["good-morning"].isEnabled)
    }

    func testNewChatDuringOutstandingWorkConfirmsWithoutOldReplyOrCompletionNotice() {
        let app = launch()
        start(app)
        send(app, "Synthetic previous request")
        XCTAssertTrue(app.staticTexts["Synthetic previous request"].waitForExistence(timeout: 5))
        app.buttons["new-conversation"].tap()
        XCTAssertTrue(app.alerts["Start a new chat?"].waitForExistence(timeout: 5))
        capture(app, "outstanding-confirmation")
        app.alerts.buttons["Start New Chat"].tap()
        XCTAssertTrue(app.staticTexts["empty-greeting"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["previous-request-summary"].exists)
        XCTAssertFalse(app.staticTexts["Synthetic previous request"].exists)
        XCTAssertFalse(app.staticTexts["This is a synthetic preview reply. No production agent was called."].exists)
        XCTAssertTrue(app.staticTexts["empty-greeting"].exists)
        capture(app, "previous-completed")
    }

    func testOlderOutcomesDoNotInjectRepliesOrRequestManagementUI() {
        for (outcome, flag, kind) in [("completed", "1", "unavailable"), ("failed", "0", "failed"), ("uncertain", "0", "uncertain")] {
            let app = launch(outcome: outcome, responseUnavailable: flag)
            start(app)
            send(app, "Synthetic old operation")
            XCTAssertTrue(app.staticTexts["Synthetic old operation"].waitForExistence(timeout: 5))
            app.buttons["new-conversation"].tap()
            XCTAssertTrue(app.alerts["Start a new chat?"].waitForExistence(timeout: 5))
            app.alerts.buttons["Start New Chat"].tap()
            if kind == "uncertain" {
                XCTAssertTrue(app.alerts["Request not confirmed"].waitForExistence(timeout: 15))
                app.alerts.buttons["OK"].tap()
            }
            XCTAssertFalse(app.buttons["previous-request-summary"].exists)
            XCTAssertFalse(app.staticTexts["Synthetic old operation"].exists)
            XCTAssertTrue(app.staticTexts["empty-greeting"].exists)
            capture(app, "previous-\(kind)")
            app.terminate()
        }
    }

    func testInterruptedProcessPreservesTrackingWithoutResponseReloadOrResubmit() {
        let app = launch(outcome: "uncertain")
        start(app)
        send(app, "Synthetic interrupted request")
        XCTAssertTrue(app.staticTexts["Synthetic interrupted request"].waitForExistence(timeout: 5))
        app.terminate()
        app.launchArguments += ["--ui-preserve-state"]
        app.launch()
        XCTAssertTrue(app.alerts["Request not confirmed"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.alerts.staticTexts["I couldn't confirm your request. If you asked me to make a change, please verify it before trying again."].exists)
        app.alerts.buttons["OK"].tap()
        XCTAssertFalse(app.staticTexts["Synthetic interrupted request"].exists)
        XCTAssertFalse(app.buttons["good-morning"].isEnabled)
        capture(app, "interrupted-uncertain")
        app.buttons["new-conversation"].tap()
        XCTAssertTrue(app.alerts["Start a new chat?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Start New Chat"].tap()
        XCTAssertTrue(app.staticTexts["empty-greeting"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.alerts["Request not confirmed"].exists)
        XCTAssertFalse(app.buttons["previous-request-summary"].exists)
        XCTAssertFalse(app.staticTexts["Synthetic interrupted request"].exists)
    }

    private func launch(outcome: String = "completed", responseUnavailable: String = "0") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launchEnvironment["CORTANA_UI_OUTCOME"] = outcome
        app.launchEnvironment["CORTANA_UI_RESPONSE_UNAVAILABLE"] = responseUnavailable
        app.launch()
        XCTAssertTrue(app.buttons["new-conversation"].waitForExistence(timeout: 10))
        return app
    }
    private func start(_ app: XCUIApplication) {
        XCTAssertTrue(wait { app.buttons["new-conversation"].isEnabled })
        app.buttons["new-conversation"].tap()
        XCTAssertTrue(wait { app.buttons["good-morning"].isEnabled })
    }
    private func send(_ app: XCUIApplication, _ text: String) {
        let input = app.descendants(matching: .any).matching(identifier: "message-input").firstMatch
        input.tap(); input.typeText(text)
        app.buttons["send-message"].tap()
    }
    private func wait(_ condition: @escaping () -> Bool) -> Bool {
        XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in condition() }, object: nil)], timeout: 10) == .completed
    }
    private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }
}
