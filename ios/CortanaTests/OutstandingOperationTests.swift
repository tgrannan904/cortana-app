import XCTest
@testable import Cortana

@MainActor
final class OutstandingOperationTests: XCTestCase {
    func testPendingWorkRequiresConfirmationAndCancelDoesNotChangeAnything() async throws {
        let transport = MockAppTransport(), markers = MemoryMarkers(), store = MemoryActiveStore()
        let model = ShellModel(transport: transport, activeStore: store, recovery: markers)
        await model.createConversation()
        let original = try XCTUnwrap(model.chat)
        await original.send("Potential consequential operation")
        let marker = try XCTUnwrap(original.marker)
        await model.createConversation()
        XCTAssertNotNil(model.confirmationMessage)
        XCTAssertTrue(model.chat === original)
        model.cancelNewChat()
        XCTAssertNil(model.confirmationMessage)
        XCTAssertEqual(try markers.load(scope: marker.scope, conversationID: marker.conversationID), marker)
        let calls = await transport.submissionCount
        XCTAssertEqual(calls, 1)
    }

    func testConfirmedNewChatRetainsOldTrackingAndReconcilesCompletionWithoutCrossChatText() async throws {
        let transport = MockAppTransport(), markers = MemoryMarkers(), store = MemoryActiveStore()
        let model = ShellModel(transport: transport, activeStore: store, recovery: markers)
        await model.createConversation()
        let original = try XCTUnwrap(model.chat)
        await original.send("PRIVATE_OLD_TURN")
        await model.createConversation()
        await model.createConversation(confirmed: true)
        let current = try XCTUnwrap(model.chat)
        XCTAssertNotEqual(current.conversationID, original.conversationID)
        XCTAssertTrue(current.messages.isEmpty)
        XCTAssertNotNil(original.marker)
        await model.pollOutstanding()
        await model.pollOutstanding()
        XCTAssertTrue(model.notices.isEmpty)
        XCTAssertTrue(current.messages.isEmpty)
        XCTAssertTrue(original.messages.isEmpty)
        XCTAssertNil(original.marker)
        let calls = await transport.submissionCount
        XCTAssertEqual(calls, 1)
    }

    func testUnavailableFailedAndUncertainOutcomesHaveDistinctNoticesAndTrackingRules() async throws {
        for (outcome, response, expected) in [(ExecutionState.completed, AssistantResponse.unavailable, OperationNotice.Kind.unavailable),
                                               (.failed, .unavailable, .failed), (.uncertain, .unavailable, .uncertain)] {
            let transport = MockAppTransport(outcome: outcome, response: response), markers = MemoryMarkers()
            let model = ShellModel(transport: transport, activeStore: MemoryActiveStore(), recovery: markers)
            await model.createConversation()
            let original = try XCTUnwrap(model.chat)
            await original.send("PRIVATE_OLD_TURN")
            await model.createConversation(confirmed: true)
            XCTAssertNotEqual(model.chat?.conversationID, original.conversationID)
            await model.pollOutstanding(); await model.pollOutstanding()
            XCTAssertEqual(original.execution?.state, outcome)
            XCTAssertEqual(model.notices.first?.kind, outcome == .uncertain ? .uncertain : nil)
            XCTAssertEqual(original.marker != nil, outcome == .uncertain)
            XCTAssertTrue(try XCTUnwrap(model.chat).messages.isEmpty)
            if expected == .uncertain { XCTAssertEqual(model.notices.first?.message, "I couldn't confirm your request. If you asked me to make a change, please verify it before trying again.") }
        }
    }

    func testRelaunchRecoversMultipleOriginalIdentitiesWithoutContentOrResubmission() async throws {
        let transport = MockAppTransport(), markers = MemoryMarkers(), store = MemoryActiveStore()
        let model = ShellModel(transport: transport, activeStore: store, recovery: markers)
        await model.createConversation()
        let first = try XCTUnwrap(model.chat); await first.send("PRIVATE_FIRST")
        await model.createConversation(confirmed: true)
        let second = try XCTUnwrap(model.chat); await second.send("PRIVATE_SECOND")
        await model.createConversation(confirmed: true)
        let finalID = model.chat?.conversationID
        let relaunched = ShellModel(transport: transport, activeStore: store, recovery: markers)
        await relaunched.resume(); await relaunched.pollOutstanding(); await relaunched.pollOutstanding()
        XCTAssertEqual(relaunched.chat?.conversationID, finalID)
        XCTAssertTrue(try XCTUnwrap(relaunched.chat).messages.isEmpty)
        XCTAssertTrue(relaunched.notices.isEmpty)
        XCTAssertTrue(relaunched.outstandingIDs.isEmpty)
        XCTAssertTrue(markers.records.isEmpty)
        let calls = await transport.submissionCount
        XCTAssertEqual(calls, 2)
    }

    func testDelayedSubmissionCompletesAfterNewChatWithoutCrossChatText() async throws {
        let transport = DelayedTurnTransport(), markers = MemoryMarkers()
        let model = ShellModel(transport: transport, activeStore: MemoryActiveStore(), recovery: markers)
        await model.createConversation()
        let previous = try XCTUnwrap(model.chat)
        let send = Task { await previous.send("PRIVATE_PENDING") }
        for _ in 0..<1000 { if await transport.waiting { break }; await Task.yield() }
        XCTAssertTrue(previous.isSubmitting)
        await model.createConversation()
        XCTAssertNotNil(model.confirmationMessage)
        await model.createConversation(confirmed: true)
        XCTAssertNotEqual(model.chat?.conversationID, previous.conversationID)
        await transport.release()
        await send.value
        XCTAssertTrue(previous.messages.isEmpty)
        XCTAssertTrue(try XCTUnwrap(model.chat).messages.isEmpty)
        XCTAssertTrue(model.notices.isEmpty)
        XCTAssertEqual(previous.execution?.response, .unavailable, "Discard retired content even when a late submit acknowledgement contains it")
        XCTAssertTrue(markers.records.isEmpty)
    }

    func testDismissingUncertainNoticeRetainsTrackingAndLaterKnownStatusCanNotify() async throws {
        let transport = RecoverableTurnTransport(), markers = MemoryMarkers()
        let model = ShellModel(transport: transport, activeStore: MemoryActiveStore(), recovery: markers)
        await model.createConversation()
        await model.chat?.send("Synthetic lost acknowledgement")
        await model.createConversation(confirmed: true)
        await model.pollOutstanding()
        let notice = try XCTUnwrap(model.notices.first)
        XCTAssertEqual(notice.kind, .uncertain)
        model.dismissNotice(notice.id)
        await model.pollOutstanding()
        XCTAssertTrue(model.notices.isEmpty)
        XCTAssertEqual(model.outstandingIDs.count, 1)
        await transport.complete()
        await model.pollOutstanding()
        XCTAssertTrue(model.notices.isEmpty)
        XCTAssertTrue(markers.records.isEmpty)
        let submits = await transport.submits
        XCTAssertEqual(submits, 1)
    }

    func testLostCreationAcknowledgementRelaunchStillRecoversOldOperation() async throws {
        let transport = LostCreationTransport(), markers = MemoryMarkers(), store = MemoryActiveStore()
        let first = ShellModel(transport: transport, activeStore: store, recovery: markers)
        await first.createConversation()
        await first.chat?.send("Synthetic outstanding")
        await first.createConversation(confirmed: true)
        XCTAssertNotNil(store.record?.creation)
        let relaunched = ShellModel(transport: transport, activeStore: store, recovery: markers)
        await relaunched.resume()
        await relaunched.pollOutstanding(); await relaunched.pollOutstanding()
        XCTAssertTrue(relaunched.notices.isEmpty)
        XCTAssertTrue(markers.records.isEmpty)
        XCTAssertTrue(try XCTUnwrap(relaunched.chat).messages.isEmpty)
    }

    func testCredentialRemovalClearsAllDisplaysAndNoticesButKeepsOriginalMarkers() async throws {
        let transport = MockAppTransport(), markers = MemoryMarkers(), access = PreviewAccess()
        let model = ShellModel(transport: transport, activeStore: MemoryActiveStore(), recovery: markers, access: access)
        access.register(model)
        await model.createConversation()
        let first = try XCTUnwrap(model.chat); await first.send("PRIVATE_AUTH")
        await model.createConversation(confirmed: true)
        let before = markers.records
        access.block()
        await model.pollOutstanding()
        XCTAssertNil(model.chat)
        XCTAssertTrue(model.notices.isEmpty)
        XCTAssertTrue(first.messages.isEmpty)
        XCTAssertEqual(markers.records, before)
        let calls = await transport.submissionCount
        XCTAssertEqual(calls, 1)
    }
}

private actor DelayedTurnTransport: AppTransport {
    var waiting = false
    var intent: Execution?
    var continuation: CheckedContinuation<Execution, Error>?
    func createConversation(requestID: UUID, previousConversationID: String?, acknowledgeOutstanding: Bool) async throws -> ConversationCreation {
        ConversationCreation(requestID: requestID, state: .completed, conversationID: UUID().uuidString)
    }
    func validate(conversationID: String) async throws -> Bool { true }
    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution {
        intent = Execution(requestID: requestID, conversationID: conversationID, state: .completed, response: .complete(["PRIVATE_LATE_REPLY"]))
        waiting = true
        return try await withCheckedThrowingContinuation { continuation = $0 }
    }
    func release() { continuation?.resume(returning: intent!); continuation = nil }
}

private actor RecoverableTurnTransport: AppTransport {
    var submits = 0
    var completed = false
    func createConversation(requestID: UUID, previousConversationID: String?, acknowledgeOutstanding: Bool) async throws -> ConversationCreation {
        ConversationCreation(requestID: requestID, state: .completed, conversationID: UUID().uuidString)
    }
    func validate(conversationID: String) async throws -> Bool { true }
    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution { submits += 1; throw AppFailure.unavailable }
    func lookup(conversationID: String, requestID: UUID) async throws -> Execution? {
        completed ? Execution(requestID: requestID, conversationID: conversationID, state: .completed) : nil
    }
    func complete() { completed = true }
}

private actor LostCreationTransport: AppTransport {
    let base = MockAppTransport()
    var creates = 0
    func createConversation(requestID: UUID, previousConversationID: String?, acknowledgeOutstanding: Bool) async throws -> ConversationCreation {
        creates += 1
        let result = try await base.createConversation(requestID: requestID, previousConversationID: previousConversationID, acknowledgeOutstanding: acknowledgeOutstanding)
        if creates == 2 { throw AppFailure.unavailable }
        return result
    }
    func validate(conversationID: String) async throws -> Bool { try await base.validate(conversationID: conversationID) }
    func lookupCreation(requestID: UUID) async throws -> ConversationCreation? { try await base.lookupCreation(requestID: requestID) }
    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution { try await base.submit(conversationID: conversationID, requestID: requestID, content: content) }
    func lookup(conversationID: String, requestID: UUID) async throws -> Execution? { try await base.lookup(conversationID: conversationID, requestID: requestID) }
}
