import XCTest

@MainActor
final class ShellUITests: XCTestCase {
    func testPreviewNavigationCreateAndReopenConversation() {
        let app = XCUIApplication()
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
        XCTAssertFalse(app.buttons["good-morning"].isEnabled)
    }

    func testSettingsDescribePreviewAndHaveNoCredentialEntry() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Not connected"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["No credential stored"].exists)
        XCTAssertEqual(app.secureTextFields.count, 0)
    }
}
