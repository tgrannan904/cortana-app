import XCTest

@MainActor
final class SingleChatUITests: XCTestCase {
    func testDefaultShellIsEmptyWithoutHistoryNavigation() {
        let app = makeApp()
        app.launch()
        XCTAssertTrue(app.buttons["new-conversation"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.tabBars.count, 0)
        XCTAssertFalse(app.staticTexts["Afternoon schedule"].exists)
        XCTAssertTrue(app.staticTexts["empty-greeting"].exists)
        XCTAssertTrue(app.buttons["settings-button"].exists)
        XCTAssertFalse(app.buttons["send-message"].isEnabled)
    }

    func testSettingsIsPresentedAsADismissibleNativeSheet() {
        let app = makeApp()
        app.launch()
        guard app.buttons["settings-button"].waitForExistence(timeout: 10) else {
            XCTFail("Settings must be an accessible header action, not a navigation tab")
            return
        }
        app.buttons["settings-button"].tap()
        XCTAssertTrue(app.buttons["settings-done"].waitForExistence(timeout: 5))
        let policy = app.descendants(matching: .any).matching(identifier: "chat-display-policy").firstMatch
        XCTAssertTrue(policy.exists)
        XCTAssertEqual(policy.label, "Chat display")
        XCTAssertEqual(policy.value as? String, "In memory")
        app.buttons["settings-done"].tap()
        XCTAssertTrue(app.staticTexts["empty-greeting"].waitForExistence(timeout: 5))
    }

    func testNewChatCannotDiscardOutstandingPreviewWork() {
        let app = makeApp()
        app.launchEnvironment["CORTANA_UI_OUTCOME"] = "uncertain"
        app.launch()
        let newChat = app.buttons["new-conversation"]
        XCTAssertTrue(newChat.waitForExistence(timeout: 10))
        newChat.tap()
        let input = app.descendants(matching: .any).matching(identifier: "message-input").firstMatch
        XCTAssertTrue(input.waitForExistence(timeout: 5))
        input.tap()
        input.typeText("Synthetic outstanding request")
        app.buttons["send-message"].tap()
        XCTAssertTrue(app.staticTexts["Synthetic outstanding request"].waitForExistence(timeout: 5))
        XCTAssertTrue(newChat.isEnabled)
        newChat.tap()
        XCTAssertTrue(app.alerts["Start a new chat?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(app.staticTexts["Synthetic outstanding request"].exists, "Cancel must preserve the current chat and its request")
    }

    private func makeApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        return app
    }
}
