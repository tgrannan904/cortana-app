import XCTest

@MainActor
final class ShellUITests: XCTestCase {
    func testPreviewNewChatStartsEmptyWithoutAConversationSelector() {
        let app = makeApp()
        app.launch()
        XCTAssertTrue(app.staticTexts["empty-greeting"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.tabBars.count, 0)
        app.buttons["new-conversation"].tap()
        XCTAssertTrue(app.staticTexts["empty-greeting"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["send-message"].isEnabled)
        XCTAssertTrue(app.buttons["good-morning"].isEnabled)
        app.buttons["new-conversation"].tap()
        XCTAssertTrue(app.staticTexts["empty-greeting"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["conversation-sample-friday"].exists)
    }

    func testMockChatSubmissionShowsCompletedReply() {
        let app = makeApp()
        app.launch()
        app.buttons["new-conversation"].tap()
        let input = editor(app)
        input.tap()
        input.typeText("A synthetic request")
        XCTAssertTrue(app.buttons["send-message"].isEnabled)
        app.buttons["send-message"].tap()
        XCTAssertTrue(app.staticTexts["A synthetic request"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["This is a synthetic preview reply. No production agent was called."].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Completed"].exists)
    }

    // Archive/reopen UI is removed by the approved T3.1 shell; model-level legacy
    // lifecycle tests remain for the separately authorized T5.1 cleanup.
    func testSettingsDismissalPreservesCurrentInMemoryMessages() {
        let app = makeApp()
        app.launch()
        app.buttons["new-conversation"].tap()
        let input = editor(app)
        input.tap()
        input.typeText("Keep this visible preview request")
        app.buttons["send-message"].tap()
        XCTAssertTrue(app.staticTexts["This is a synthetic preview reply. No production agent was called."].waitForExistence(timeout: 10))
        app.buttons["settings-button"].tap()
        XCTAssertTrue(app.buttons["settings-done"].waitForExistence(timeout: 5))
        app.buttons["settings-done"].tap()
        XCTAssertTrue(app.staticTexts["Keep this visible preview request"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["This is a synthetic preview reply. No production agent was called."].exists)
    }

    func testExternalLinkShowsHostConfirmationAndCanBeCancelled() throws {
        let app = makeApp()
        let fixture: [String: Any] = ["conversationID": "link-test", "messages": [
            ["id": "link-message", "role": "assistant",
             "content": "[Example details](https://example.com/preview)"]
        ]]
        app.launchEnvironment["CORTANA_UI_FIXTURE"] = String(data: try JSONSerialization.data(withJSONObject: fixture), encoding: .utf8)
        app.launch()
        let link = app.buttons["external-link-example.com"]
        XCTAssertTrue(link.waitForExistence(timeout: 5))
        link.tap()
        XCTAssertTrue(app.buttons["Open in browser"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Open example.com?"].exists)
        app.buttons["Cancel"].tap()
        XCTAssertTrue(link.exists)
    }

    func testCredentialRemovalPausesAccessAndReplacementRestoresEmptyPreview() {
        let app = makeApp()
        app.launch()
        openCredentials(app)
        let field = app.secureTextFields["app-credential"]
        field.tap()
        field.typeText(UUID().uuidString + UUID().uuidString)
        app.buttons["Store credential"].tap()
        XCTAssertTrue(app.staticTexts["Credential stored securely"].waitForExistence(timeout: 5))
        app.buttons["Remove local credential"].tap()
        dismissCredentials(app)
        XCTAssertTrue(app.staticTexts["Access paused"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["new-conversation"].isEnabled)
        XCTAssertFalse(app.staticTexts["Afternoon schedule"].exists)
        openCredentials(app)
        field.tap()
        field.typeText(UUID().uuidString + UUID().uuidString)
        app.buttons["Store credential"].tap()
        dismissCredentials(app)
        XCTAssertTrue(app.staticTexts["empty-greeting"].waitForExistence(timeout: 5))
    }

    func testGoodMorningPreviewUsesOrdinaryChatExecution() {
        let app = makeApp()
        app.launch()
        app.buttons["new-conversation"].tap()
        app.buttons["good-morning"].tap()
        XCTAssertTrue(app.staticTexts["Good morning"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["This is a synthetic preview reply. No production agent was called."].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Completed"].exists)
    }

    func testSettingsDescribePreviewAndHaveSecureCredentialEntry() {
        let app = makeApp()
        app.launch()
        openCredentials(app)
        let status = app.descendants(matching: .any).matching(identifier: "credential-server-status").firstMatch
        XCTAssertTrue(status.exists)
        XCTAssertEqual(status.label, "Server")
        XCTAssertEqual(status.value as? String, "Not connected")
        XCTAssertTrue(app.staticTexts["No credential stored"].exists)
        XCTAssertTrue(app.secureTextFields["app-credential"].exists)
    }

    private func makeApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        return app
    }

    private func editor(_ app: XCUIApplication) -> XCUIElement {
        let input = app.descendants(matching: .any).matching(identifier: "message-input").firstMatch
        XCTAssertTrue(input.waitForExistence(timeout: 5))
        return input
    }

    private func openCredentials(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["settings-button"].waitForExistence(timeout: 10))
        app.buttons["settings-button"].tap()
        XCTAssertTrue(app.buttons["manage-credentials"].waitForExistence(timeout: 5))
        app.buttons["manage-credentials"].tap()
        XCTAssertTrue(app.secureTextFields["app-credential"].waitForExistence(timeout: 5))
    }

    private func dismissCredentials(_ app: XCUIApplication) {
        app.navigationBars.buttons["Settings"].tap()
        XCTAssertTrue(app.buttons["settings-done"].waitForExistence(timeout: 5))
        app.buttons["settings-done"].tap()
    }
}
