import XCTest
@testable import Cortana

@MainActor
final class ChatStateTests: XCTestCase {
    func testEmptyShellResumeDoesNotRequestHistoricalMessages() async {
        let transport = ShellResumeTransport()
        let state = ChatState(conversationID: "current", transport: transport, recovery: MemoryMarkers(), scope: "shell")
        await state.resume()
        XCTAssertTrue(state.messages.isEmpty)
        XCTAssertTrue(state.canSend)
    }

    func testEmptyShellResumeStillChecksAndRetainsUnknownPendingIdentity() async throws {
        let transport = ShellResumeTransport()
        let markers = MemoryMarkers()
        let marker = RequestMarker(requestID: UUID(), conversationID: "current", scope: "shell")
        try markers.save(marker)
        let state = ChatState(conversationID: "current", transport: transport, recovery: markers, scope: "shell")
        await state.resume()
        let lookups = await transport.statusLookups
        XCTAssertEqual(lookups, 1)
        XCTAssertEqual(state.marker, marker)
        XCTAssertTrue(state.unresolved)
        XCTAssertFalse(state.canSend)
        XCTAssertEqual(try markers.load(scope: "shell", conversationID: "current"), marker)
    }

    private func make(_ transport: MockAppTransport, store: any RequestRecoveryStoring = MemoryMarkers()) -> ChatState {
        ChatState(conversationID: "one", transport: transport, recovery: store, scope: "test-owner")
    }
    private func server(outcome: ExecutionState = .completed, lost: Bool = false) -> MockAppTransport {
        MockAppTransport(conversationIDs: ["one"], outcome: outcome, loseAcknowledgement: lost)
    }

    func testAcceptedTurnProgressesToCompletedWithoutResubmission() async {
        let transport = server()
        let state = make(transport)
        await state.send("  Original text  ")
        XCTAssertEqual(state.execution?.state, .pending)
        await state.poll()
        XCTAssertEqual(state.execution?.state, .running)
        await state.poll()
        XCTAssertEqual(state.execution?.state, .completed)
        XCTAssertEqual(state.messages.first?.content, "  Original text  ")
        XCTAssertEqual(state.messages.last?.role, .assistant)
        let count = await transport.submissionCount
        XCTAssertEqual(count, 1)
    }

    func testLostAcknowledgementRecoversAfterRecreatingClientWithoutMessageBody() async throws {
        let transport = server(lost: true)
        let store = MemoryMarkers()
        let first = make(transport, store: store)
        await first.send("Never persist this conversation content")
        XCTAssertTrue(first.unresolved)
        let marker = try XCTUnwrap(store.load(scope: "test-owner", conversationID: "one"))
        let second = make(transport, store: store)
        await second.resume()
        XCTAssertEqual(second.execution?.requestID, marker.requestID)
        await second.poll()
        XCTAssertEqual(second.execution?.state, .completed)
        XCTAssertEqual(second.messages.map(\.role), [.assistant])
        XCTAssertFalse(second.messages.contains { $0.content == "Never persist this conversation content" })
        XCTAssertNil(try store.load(scope: "test-owner", conversationID: "one"))
        let count = await transport.submissionCount
        XCTAssertEqual(count, 1)
    }

    func testUnknownLookupNeverAuthorizesAutomaticOrManualResend() async throws {
        let transport = server()
        let store = MemoryMarkers()
        let marker = RequestMarker(requestID: UUID(), conversationID: "one", scope: "test-owner")
        try store.save(marker)
        let state = make(transport, store: store)
        await state.resume()
        await state.poll()
        await state.send("Do not dispatch")
        XCTAssertTrue(state.unresolved)
        XCTAssertFalse(state.canSend)
        XCTAssertEqual(try store.load(scope: "test-owner", conversationID: "one"), marker)
        let count = await transport.submissionCount
        XCTAssertEqual(count, 0)
    }

    func testDelayedOriginalAcceptanceCanBeRecoveredAfterUnknownLookup() async throws {
        let transport = server()
        let store = MemoryMarkers()
        let marker = RequestMarker(requestID: UUID(), conversationID: "one", scope: "test-owner")
        try store.save(marker)
        let state = make(transport, store: store)
        await state.resume()
        XCTAssertTrue(state.unresolved)
        _ = try await transport.submit(conversationID: "one", requestID: marker.requestID, content: "Original delayed request")
        await state.poll()
        await state.poll()
        XCTAssertEqual(state.execution?.state, .completed)
        XCTAssertFalse(state.unresolved)
        let count = await transport.submissionCount
        XCTAssertEqual(count, 1)
    }

    func testUncertainOutcomeRetainsIdentityAndBlocksFurtherTurns() async throws {
        let transport = server(outcome: .uncertain)
        let store = MemoryMarkers()
        let state = make(transport, store: store)
        await state.send("Potential write")
        await state.poll()
        await state.poll()
        await state.send("Must not execute")
        XCTAssertEqual(state.execution?.state, .uncertain)
        XCTAssertFalse(state.canSend)
        XCTAssertNotNil(try store.load(scope: "test-owner", conversationID: "one"))
        let count = await transport.submissionCount
        XCTAssertEqual(count, 1)
    }

    func testKnownFailureIsVisibleWithoutFabricatingAnAssistantReply() async {
        let transport = server(outcome: .failed)
        let state = make(transport)
        await state.send("Synthetic failure")
        await state.poll()
        await state.poll()
        XCTAssertEqual(state.execution?.state, .failed)
        XCTAssertFalse(state.messages.contains { $0.role == .assistant })
        XCTAssertNotNil(state.errorMessage)
    }

    func testMarkerWriteFailurePreventsDispatch() async {
        let transport = server()
        let store = MemoryMarkers()
        store.failWrites = true
        let state = make(transport, store: store)
        await state.send("Do not dispatch without recovery metadata")
        XCTAssertNotNil(state.errorMessage)
        let count = await transport.submissionCount
        XCTAssertEqual(count, 0)
    }

    func testInvalidAndOverlappingSubmissionsNeverDispatch() async {
        let transport = server()
        let state = make(transport)
        await state.send(" \n ")
        await state.send(String(repeating: "x", count: 16_001))
        let initial = await transport.submissionCount
        XCTAssertEqual(initial, 0)
        XCTAssertNotNil(state.errorMessage)
        await state.send("First intent")
        await state.send("Overlapping intent")
        let count = await transport.submissionCount
        XCTAssertEqual(count, 1)
    }

    func testRequestIdentityConflictPreservesRecoveryMarkerForReview() async throws {
        let store = MemoryMarkers()
        let state = ChatState(conversationID: "one", transport: ConflictingTransport(), recovery: store, scope: "test-owner")
        await state.send("Potentially conflicting intent")
        XCTAssertNotNil(try store.load(scope: "test-owner", conversationID: "one"))
        XCTAssertTrue(state.unresolved)
        XCTAssertFalse(state.canSend)
    }

    func testFileStoreRecoversOnlyNonContentMetadataAndSeparatesOwnerScope() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathComponent("requests.json")
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let marker = RequestMarker(requestID: UUID(), conversationID: "opaque-conversation", scope: "owner-server-scope")
        try FileRecoveryStore(url: url).save(marker)
        let reopened = FileRecoveryStore(url: url)
        XCTAssertEqual(try reopened.load(scope: marker.scope, conversationID: marker.conversationID), marker)
        XCTAssertNil(try reopened.load(scope: "different-owner", conversationID: marker.conversationID))
        XCTAssertEqual(try reopened.markers(scope: marker.scope), [marker])
        XCTAssertTrue(try reopened.markers(scope: "different-owner").isEmpty)
        let records = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [[String: Any]])
        XCTAssertEqual(Set(try XCTUnwrap(records.first).keys), ["requestID", "conversationID", "scope"])
    }
}

@MainActor
final class MemoryMarkers: RequestRecoveryStoring {
    var records: [RequestMarker] = []
    var failWrites = false
    var failRemovals = false
    func markers(scope: String) throws -> [RequestMarker] { records.filter { $0.scope == scope } }
    func load(scope: String, conversationID: String) throws -> RequestMarker? {
        records.first { $0.scope == scope && $0.conversationID == conversationID }
    }
    func save(_ marker: RequestMarker) throws {
        if failWrites { throw AppFailure.unavailable }
        records.removeAll { $0.scope == marker.scope && $0.conversationID == marker.conversationID }
        records.append(marker)
    }
    func remove(scope: String, conversationID: String) throws {
        if failRemovals { throw AppFailure.unavailable }
        records.removeAll { $0.scope == scope && $0.conversationID == conversationID }
    }
}

private struct ConflictingTransport: AppTransport {
    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution { throw AppFailure.conflict }
}

private actor ShellResumeTransport: AppTransport {
    var statusLookups = 0
    func lookup(conversationID: String, requestID: UUID) async throws -> Execution? {
        statusLookups += 1
        return nil
    }
}
