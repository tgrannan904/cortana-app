import XCTest
@testable import Cortana

@MainActor
final class RequestIdentityTests: XCTestCase {
    func testDuplicateIdentityReturnsSameOperationAndRejectsPayloadOrTargetChanges() async throws {
        let transport = MockAppTransport(conversationIDs: ["one", "two"])
        let id = UUID()
        let accepted = try await transport.submit(conversationID: "one", requestID: id, content: "Original")
        let repeated = try await transport.submit(conversationID: "one", requestID: id, content: "Original")
        XCTAssertEqual(accepted, repeated)
        for (target, text) in [("one", "Changed"), ("two", "Original")] {
            do { _ = try await transport.submit(conversationID: target, requestID: id, content: text); XCTFail("Conflicting identity accepted") }
            catch { XCTAssertEqual(error as? AppFailure, .conflict) }
        }
        let wrongTarget = try await transport.lookup(conversationID: "two", requestID: id)
        XCTAssertNil(wrongTarget)
        _ = try await transport.lookup(conversationID: "one", requestID: id)
        let completed = try await transport.lookup(conversationID: "one", requestID: id)
        let repeatedCompletion = try await transport.submit(conversationID: "one", requestID: id, content: "Original")
        XCTAssertEqual(completed, repeatedCompletion)
    }

    func testMissingTargetIsRejectedWithoutFabricatingAnOperation() async throws {
        let transport = MockAppTransport()
        let id = UUID()
        do { _ = try await transport.submit(conversationID: "missing", requestID: id, content: "Do not execute"); XCTFail("Missing target accepted") }
        catch { XCTAssertEqual(error as? AppFailure, .invalidInput) }
        let missing = try await transport.lookup(conversationID: "missing", requestID: id)
        XCTAssertNil(missing)
    }

    func testNewChatLeavesOutstandingOperationBoundToPreviousTarget() async throws {
        let transport = MockAppTransport()
        let old = try await transport.createConversation(requestID: UUID(), previousConversationID: nil, acknowledgeOutstanding: true)
        let id = UUID()
        _ = try await transport.submit(conversationID: old.conversationID!, requestID: id, content: "Original request")
        let new = try await transport.createConversation(requestID: UUID(), previousConversationID: nil, acknowledgeOutstanding: true)
        XCTAssertNotEqual(old.conversationID!, new.conversationID!)
        let wrong = try await transport.lookup(conversationID: new.conversationID!, requestID: id)
        XCTAssertNil(wrong)
        _ = try await transport.lookup(conversationID: old.conversationID!, requestID: id)
        let completed = try await transport.lookup(conversationID: old.conversationID!, requestID: id)
        XCTAssertEqual(completed?.state, .completed)
        XCTAssertEqual(completed?.conversationID, old.conversationID!)
    }
}
