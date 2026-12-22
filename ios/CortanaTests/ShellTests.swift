import XCTest
@testable import Cortana

@MainActor
final class ShellTests: XCTestCase {
    func testStartupDoesNotFabricateAConversation() {
        let model = ShellModel(transport: MockAppTransport(), recovery: MemoryMarkers())
        XCTAssertNil(model.selectedConversation)
        XCTAssertFalse(model.isLoading)
        XCTAssertNil(model.errorMessage)
    }

    func testNewConversationSelectsFreshIdentityWithoutChangingPreviousTarget() async throws {
        let existing = Conversation(id: "existing")
        let transport = MockAppTransport(conversationIDs: [existing.id])
        let model = ShellModel(transport: transport, recovery: MemoryMarkers(), initialConversation: existing)
        await model.createConversation()
        XCTAssertNotEqual(model.selectedConversation?.id, existing.id)
        XCTAssertNotNil(model.selectedConversation)
        // New Chat must not delete or modify the previous operation's target.
        let id = UUID()
        let accepted = try await transport.submit(conversationID: existing.id, requestID: id, content: "Still available")
        XCTAssertEqual(accepted.conversationID, existing.id)
    }

    func testCreateFailurePreservesCurrentBindingAndShowsSafeError() async {
        let current = Conversation(id: "current")
        let model = ShellModel(transport: FailingTransport(), recovery: MemoryMarkers(), initialConversation: current)
        await model.createConversation()
        XCTAssertEqual(model.selectedConversation, current)
        XCTAssertNil(model.errorMessage)
        XCTAssertEqual(model.notices.first?.kind, .uncertain)
        XCTAssertFalse(model.isLoading)
    }

    func testMockCreatesDistinctOpaqueIdentities() async throws {
        let transport = MockAppTransport()
        let first = try await transport.createConversation(requestID: UUID(), previousConversationID: nil, acknowledgeOutstanding: true)
        let second = try await transport.createConversation(requestID: UUID(), previousConversationID: nil, acknowledgeOutstanding: true)
        XCTAssertNotEqual(first.conversationID, second.conversationID)
        XCTAssertNotNil(first.conversationID.flatMap(UUID.init(uuidString:)))
    }

    func testBlockedDisplayCannotCreateOrRestoreBinding() async {
        let model = ShellModel(transport: MockAppTransport(), recovery: MemoryMarkers())
        model.clearPrivateDisplay()
        await model.createConversation()
        XCTAssertNil(model.selectedConversation)
        model.allowPrivateDisplay()
        await model.createConversation()
        XCTAssertNotNil(model.selectedConversation)
    }
}

private struct FailingTransport: AppTransport {
}
