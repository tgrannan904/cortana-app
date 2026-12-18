import XCTest

@MainActor
final class ShellUITests: XCTestCase {
    func testPreviewNavigationCreateAndReopenConversation() {
        let app = makeApp()
        app.launch()
        XCTAssertTrue(app.staticTexts["Local preview · no server connection"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Afternoon schedule"].exists)
        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.buttons["conversation-sample-friday"].waitForExistence(timeout: 5))
        app.buttons["conversation-sample-friday"].tap()
        XCTAssertTrue(app.staticTexts["Friday preparation"].waitForExistence(timeout: 5))
        app.buttons["new-conversation"].tap()
        XCTAssertTrue(app.staticTexts["How can I help you today?"].waitForExistence(timeout: 5))
        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.buttons.matching(identifier: "conversation-new").firstMatch.waitForExistence(timeout: 5))
        app.buttons["conversation-sample-afternoon"].tap()
        XCTAssertTrue(app.staticTexts["Afternoon schedule"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["send-message"].isEnabled)
        XCTAssertTrue(app.buttons["good-morning"].isEnabled)
    }

    func testMockChatSubmissionShowsCompletedReply() {
        let app = makeApp()
        app.launch()
        app.buttons["new-conversation"].tap()
        let input = app.textFields["message-input"]
        XCTAssertTrue(input.waitForExistence(timeout: 5))
        input.tap()
        input.typeText("A synthetic request")
        XCTAssertTrue(app.buttons["send-message"].isEnabled)
        app.buttons["send-message"].tap()
        XCTAssertTrue(app.staticTexts["A synthetic request"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["This is a synthetic preview reply. No production agent was called."].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Completed"].exists)
    }

    func testArchiveBrowseAndRestoreConversation() {
        let app = makeApp()
        app.launch()
        app.tabBars.buttons["History"].tap()
        let actions = app.buttons["actions-sample-afternoon"]
        XCTAssertTrue(actions.waitForExistence(timeout: 5))
        actions.tap()
        app.buttons["Archive"].tap()
        app.segmentedControls.buttons["Archived"].tap()
        let archived = app.buttons["conversation-sample-afternoon"]
        XCTAssertTrue(archived.waitForExistence(timeout: 5))
        archived.tap()
        XCTAssertTrue(app.staticTexts["Archived conversation"].waitForExistence(timeout: 5))
        app.buttons["Restore conversation"].tap()
        let gone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: app.staticTexts["Archived conversation"])
        wait(for: [gone], timeout: 5)
        XCTAssertTrue(app.textFields["message-input"].isEnabled)
    }

    func testExternalLinkShowsHostConfirmationAndCanBeCancelled() {
        let app = makeApp()
        app.launch()
        let link = app.buttons["external-link-example.com"]
        XCTAssertTrue(link.waitForExistence(timeout: 5))
        link.tap()
        XCTAssertTrue(app.buttons["Open in browser"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Open example.com?"].exists)
        app.buttons["Cancel"].tap()
        XCTAssertTrue(link.exists)
    }

    private func makeApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        return app
    }

    func testCredentialRemovalPausesAccessAndReplacementRestoresPreview() {
        let app = makeApp()
        app.launch()
        app.tabBars.buttons["Settings"].tap()
        let field = app.secureTextFields["app-credential"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(UUID().uuidString + UUID().uuidString)
        app.buttons["Store credential"].tap()
        XCTAssertTrue(app.staticTexts["Credential stored securely"].waitForExistence(timeout: 5))
        app.buttons["Remove local credential"].tap()
        app.tabBars.buttons["Chat"].tap()
        XCTAssertTrue(app.staticTexts["Access paused"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Afternoon schedule"].exists)
        app.tabBars.buttons["Settings"].tap()
        field.tap()
        field.typeText(UUID().uuidString + UUID().uuidString)
        app.buttons["Store credential"].tap()
        app.tabBars.buttons["Chat"].tap()
        XCTAssertTrue(app.staticTexts["Afternoon schedule"].waitForExistence(timeout: 5))
    }

    func testGoodMorningPreviewUsesOrdinaryChatExecution() {
        let app = makeApp()
        app.launch()
        app.buttons["new-conversation"].tap()
        app.buttons["good-morning"].tap()
        XCTAssertTrue(app.staticTexts["Good morning"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["This is a synthetic preview reply. No production agent was called."].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Completed"].exists)
    }

    func testSettingsDescribePreviewAndHaveSecureCredentialEntry() {
        let app = makeApp()
        app.launch()
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Not connected"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["No credential stored"].exists)
        XCTAssertTrue(app.secureTextFields["app-credential"].exists)
    }
}
