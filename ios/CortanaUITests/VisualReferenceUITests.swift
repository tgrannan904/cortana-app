import XCTest
import UIKit

// Synthetic visual data lives in the UI-test target, never the app's normal startup.
@MainActor
final class VisualReferenceUITests: XCTestCase {
    func testCaptureEmptyConversation() throws {
        let app = try makeApp()
        app.launch()
        XCTAssertTrue(app.staticTexts["empty-greeting"].waitForExistence(timeout: 10))
        app.buttons["new-conversation"].tap()
        XCTAssertTrue(app.buttons["good-morning"].isEnabled)
        capture(app, "after-empty")
    }

    func testCaptureActiveChat() throws {
        let app = try makeApp(messages: activeMessages)
        app.launch()
        XCTAssertTrue(app.staticTexts["When am I free this afternoon?"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Could I fit in a 45-minute walk?"].exists)
        capture(app, "after-active-chat", userText: "When am I free this afternoon?")
    }

    func testCaptureCalendarResponse() throws {
        let app = try makeApp(messages: [
            message("calendar-user", "user", "What’s on my calendar today?"),
            message("calendar-answer", "assistant", "## Today’s schedule\n\nMonday, Dec 21 · Central time\n\n**9:00 AM**    **Engineering standup**\n\nWork · 30 min\n\n**2:00 PM**    **Product check-in**\n\nWork · 30 min\n\n**4:30 PM**    **Family appointment**\n\nFamily · 1 hr")
        ])
        app.launch()
        XCTAssertTrue(app.staticTexts["What’s on my calendar today?"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Today’s schedule"].exists)
        capture(app, "after-calendar-response")
    }

    func testCaptureSettingsSheet() throws {
        let app = try makeApp()
        app.launch()
        XCTAssertTrue(app.buttons["settings-button"].waitForExistence(timeout: 10))
        app.buttons["settings-button"].tap()
        XCTAssertTrue(app.buttons["settings-done"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["manage-credentials"].exists)
        capture(app, "after-settings-sheet")
    }

    func testCaptureDarkAppearance() throws {
        let app = try makeApp(messages: activeMessages, dark: true)
        app.launch()
        XCTAssertTrue(app.staticTexts["When am I free this afternoon?"].waitForExistence(timeout: 10))
        capture(app, "after-dark-appearance", userText: "When am I free this afternoon?")
    }

    func testCaptureNativeKeyboardOpen() throws {
        let app = try makeApp(messages: Array(activeMessages.prefix(2)))
        app.launch()
        XCTAssertTrue(app.staticTexts["When am I free this afternoon?"].waitForExistence(timeout: 10))
        let input = app.descendants(matching: .any).matching(identifier: "message-input").firstMatch
        input.tap()
        input.typeText("Could I fit in a walk?")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(input.isHittable)
        XCTAssertTrue(app.buttons["send-message"].isHittable)
        let keyboardTop = app.keyboards.firstMatch.frame.minY
        XCTAssertLessThanOrEqual(input.frame.maxY, keyboardTop + 1)
        capture(app, "after-keyboard-open", userText: "When am I free this afternoon?")
    }

    func testAccessibilityTextKeepsNativeActionsReachable() throws {
        let app = try makeApp()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        XCTAssertTrue(app.buttons["settings-button"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["settings-button"].isHittable)
        XCTAssertTrue(app.buttons["new-conversation"].isHittable)
        app.buttons["new-conversation"].tap()
        XCTAssertTrue(app.buttons["good-morning"].isHittable)
        XCTAssertTrue(app.staticTexts["empty-greeting"].exists)
        capture(app, "after-large-text")
    }

    private var activeMessages: [[String: Any]] {
        [message("user-1", "user", "When am I free this afternoon?"),
         message("assistant-1", "assistant", "**You’re free from 2:30 to 4:30 PM.**\n\nYour next appointment is at 4:30."),
         message("user-2", "user", "Could I fit in a 45-minute walk?"),
         message("assistant-2", "assistant", "Yes. A walk from 3:00 to 3:45 PM leaves 45 minutes before you go.")]
    }

    private func message(_ id: String, _ role: String, _ content: String) -> [String: Any] {
        ["id": id, "role": role, "content": content]
    }

    private func makeApp(messages: [[String: Any]]? = nil, dark: Bool = false) throws -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        if let messages {
            let fixture: [String: Any] = ["conversationID": "visual-fixture", "messages": messages]
            app.launchEnvironment["CORTANA_UI_FIXTURE"] = String(data: try JSONSerialization.data(withJSONObject: fixture), encoding: .utf8)
        }
        if dark { app.launchEnvironment["CORTANA_UI_DARK"] = "1" }
        return app
    }

    private func capture(_ app: XCUIApplication, _ name: String, userText: String? = nil) {
        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let userText {
            // Verify drawn glyphs as well as accessibility existence. UIKit image
            // point dimensions differ from the underlying screenshot pixel size.
            let frame = app.staticTexts[userText].frame
            guard let image = screenshot.image.cgImage else {
                XCTFail("Screenshot must expose its pixel image")
                return
            }
            let scale = CGFloat(image.width) / app.frame.width
            let rect = CGRect(x: frame.minX * scale, y: frame.minY * scale,
                              width: frame.width * scale, height: frame.height * scale)
            guard let cropped = image.cropping(to: rect),
                  let context = CGContext(data: nil, width: cropped.width, height: cropped.height,
                      bitsPerComponent: 8, bytesPerRow: cropped.width * 4,
                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
                  let pixels = context.data?.assumingMemoryBound(to: UInt8.self) else {
                XCTFail("User text must have a drawable screenshot region")
                return
            }
            context.draw(cropped, in: CGRect(x: 0, y: 0, width: cropped.width, height: cropped.height))
            let whitePixels = (0..<(cropped.width * cropped.height)).filter { index in
                let offset = index * 4
                return pixels[offset] > 230 && pixels[offset + 1] > 230 && pixels[offset + 2] > 230
            }.count
            XCTAssertGreaterThan(whitePixels, 10, "White user text must be visibly drawn on the teal bubble, not merely exposed to accessibility")
        }
    }
}
