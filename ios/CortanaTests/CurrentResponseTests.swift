import XCTest
@testable import Cortana

@MainActor
final class CurrentResponseTests: XCTestCase {
    func testConnectedMultipartResponseIsCompleteWithoutHistoryReadsOrDuplicateRows() async throws {
        let parts = [String(repeating: "Complete visible text. ", count: 400), "Second **visible** part"]
        let transport = CurrentResultTransport(response: .complete(parts))
        let markers = MemoryMarkers()
        let state = ChatState(conversationID: "current", transport: transport, recovery: markers, scope: "owner")
        await state.send("  Original input  ")
        await state.poll()
        await state.poll()
        await state.resume()
        XCTAssertEqual(state.messages.map(\.content), ["  Original input  "] + parts)
        XCTAssertEqual(state.messages.map(\.role), [.user, .assistant, .assistant])
        XCTAssertEqual(Set(state.messages.map(\.id)).count, 3)
        XCTAssertNil(state.marker)
        XCTAssertFalse(state.unresolved)
        XCTAssertNil(state.errorMessage)
        let submits = await transport.submits
        XCTAssertEqual(submits, 1)
    }

    func testVerifiedCompletionWithMissingOrIncompleteResponseIsDistinctFromUncertainty() async throws {
        for response in [AssistantResponse.unavailable, .incomplete, .complete([])] {
            let transport = CurrentResultTransport(response: response)
            let markers = MemoryMarkers()
            let marker = RequestMarker(requestID: UUID(), conversationID: "current", scope: "owner")
            try markers.save(marker)
            let state = ChatState(conversationID: "current", transport: transport, recovery: markers, scope: "owner")
            await state.resume()
            XCTAssertEqual(state.execution?.state, .completed)
            XCTAssertTrue(state.messages.isEmpty)
            XCTAssertEqual(state.errorMessage, "Request finished. The original response is unavailable.")
            XCTAssertNil(try markers.load(scope: "owner", conversationID: "current"))
            XCTAssertFalse(state.unresolved)
            XCTAssertTrue(state.canSend)
        }
    }

    func testVerifiedCompletionSurvivesRecoveryCleanupFailureWithoutClaimingUncertainty() async throws {
        let markers = MemoryMarkers(); markers.failRemovals = true
        let transport = CurrentResultTransport(response: .complete(["Verified complete reply"]))
        let state = ChatState(conversationID: "current", transport: transport, recovery: markers, scope: "owner")
        await state.send("Synthetic request")
        await state.poll()
        XCTAssertEqual(state.execution?.state, .completed)
        XCTAssertFalse(state.unresolved, "A local cleanup error does not erase observed completion evidence")
        XCTAssertEqual(state.messages.last?.content, "Verified complete reply")
        XCTAssertFalse(state.errorMessage?.contains("couldn't confirm") == true)
        XCTAssertFalse(state.errorMessage?.localizedCaseInsensitiveContains("check status") == true, "Recovery must proceed automatically without directing the owner to a removed control")
        XCTAssertNotNil(state.marker, "Keep the original marker until durable cleanup succeeds")
        XCTAssertFalse(state.canSend)
        markers.failRemovals = false
        await state.poll()
        XCTAssertNil(state.marker)
        XCTAssertEqual(state.messages.filter { $0.role == .assistant }.count, 1)
        let submits = await transport.submits
        XCTAssertEqual(submits, 1)
    }

    func testWrongRequestOrTargetCannotSupplyResponseOrClearTracking() async throws {
        for wrongTarget in [false, true] {
            let transport = CurrentResultTransport(response: .complete(["Must not display"]), wrongTarget: wrongTarget, wrongRequest: !wrongTarget)
            let markers = MemoryMarkers()
            let marker = RequestMarker(requestID: UUID(), conversationID: "current", scope: "owner")
            try markers.save(marker)
            let state = ChatState(conversationID: "current", transport: transport, recovery: markers, scope: "owner")
            await state.resume()
            XCTAssertTrue(state.messages.isEmpty)
            XCTAssertTrue(state.unresolved)
            XCTAssertEqual(state.marker, marker)
            XCTAssertEqual(state.errorMessage, "I couldn't confirm your request. If you asked me to make a change, please verify it before trying again.")
        }
    }

    func testOverlappingStatusLookupsDoNotDuplicateReplyOrUndoVerifiedCompletion() async throws {
        for lateResultExists in [false, true] {
            let transport = OverlappingResultTransport()
            let markers = MemoryMarkers()
            let marker = RequestMarker(requestID: UUID(), conversationID: "current", scope: "owner")
            try markers.save(marker)
            let state = ChatState(conversationID: "current", transport: transport, recovery: markers, scope: "owner")
            let first = Task { await state.resume() }
            for _ in 0..<100 { if await transport.waiting == 1 { break }; await Task.yield() }
            let second = Task { await state.poll() }
            for _ in 0..<100 { if await transport.waiting == 2 { break }; await Task.yield() }
            let known = Execution(requestID: marker.requestID, conversationID: "current", state: .completed, response: .complete(["One complete response"]))
            await transport.release(index: 0, result: known)
            await first.value
            await transport.release(index: 1, result: lateResultExists ? known : nil)
            await second.value
            XCTAssertEqual(state.messages.map(\.content), ["One complete response"])
            XCTAssertEqual(state.execution?.state, .completed)
            XCTAssertTrue(state.canSend)
            XCTAssertFalse(state.unresolved)
            XCTAssertNil(state.errorMessage)
            XCTAssertNil(try markers.load(scope: "owner", conversationID: "current"))
        }
    }

    func testLateCurrentReplyCannotRestorePrivateDisplayAfterAccessRemoval() async throws {
        let transport = SuspendedResultTransport()
        let markers = MemoryMarkers()
        let marker = RequestMarker(requestID: UUID(), conversationID: "current", scope: "owner")
        try markers.save(marker)
        let access = PreviewAccess()
        let state = ChatState(conversationID: "current", transport: transport, recovery: markers, scope: "owner", access: access)
        let task = Task { await state.resume() }
        for _ in 0..<100 { if await transport.waiting { break }; await Task.yield() }
        let waiting = await transport.waiting
        XCTAssertTrue(waiting)
        access.block()
        await transport.release(marker)
        await task.value
        XCTAssertTrue(state.messages.isEmpty)
        XCTAssertNil(state.execution)
        XCTAssertFalse(state.canSend)
        XCTAssertEqual(try markers.load(scope: "owner", conversationID: "current"), marker)
    }

}

private actor CurrentResultTransport: AppTransport {
    let response: AssistantResponse
    var wrongTarget = false
    var wrongRequest = false
    var submits = 0
    init(response: AssistantResponse, wrongTarget: Bool = false, wrongRequest: Bool = false) {
        self.response = response; self.wrongTarget = wrongTarget; self.wrongRequest = wrongRequest
    }
    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution {
        submits += 1
        return Execution(requestID: requestID, conversationID: conversationID, state: .pending)
    }
    func lookup(conversationID: String, requestID: UUID) async throws -> Execution? {
        Execution(requestID: wrongRequest ? UUID() : requestID, conversationID: wrongTarget ? "other" : conversationID, state: .completed, response: response)
    }
}

private actor SuspendedResultTransport: AppTransport {
    var waiting = false
    private var continuation: CheckedContinuation<Execution?, Error>?
    func lookup(conversationID: String, requestID: UUID) async throws -> Execution? {
        waiting = true
        return try await withCheckedThrowingContinuation { continuation = $0 }
    }
    func release(_ marker: RequestMarker) {
        continuation?.resume(returning: Execution(requestID: marker.requestID, conversationID: marker.conversationID, state: .completed, response: .complete(["Private late reply"])))
        continuation = nil
    }
}

private actor OverlappingResultTransport: AppTransport {
    private var continuations: [CheckedContinuation<Execution?, Error>] = []
    var waiting: Int { continuations.count }
    func lookup(conversationID: String, requestID: UUID) async throws -> Execution? {
        try await withCheckedThrowingContinuation { continuations.append($0) }
    }
    func release(index: Int, result: Execution?) { continuations[index].resume(returning: result) }
}
