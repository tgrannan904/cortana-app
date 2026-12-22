import XCTest
@testable import Cortana

@MainActor
final class RecoveryPresentationTests: XCTestCase {
    private let warning = "I couldn't confirm your request. If you asked me to make a change, please verify it before trying again."

    func testCurrentUncertaintyWarnsOnceAndDurableAcknowledgementDoesNotClearTracking() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let markerURL = directory.appendingPathComponent("requests.json")
        let activeURL = directory.appendingPathComponent("active.json")
        let transport = MockAppTransport(outcome: .uncertain)
        let first = ShellModel(transport: transport, activeStore: FileActiveConversationStore(url: activeURL), recovery: FileRecoveryStore(url: markerURL))
        await first.createConversation()
        await first.chat?.send("PRIVATE_SYNTHETIC_CHANGE")
        await first.pollOutstanding(); await first.pollOutstanding()
        let marker = try XCTUnwrap(first.chat?.marker)
        let notice = try XCTUnwrap(first.notices.first)
        XCTAssertEqual(notice.message, warning)
        first.dismissNotice(notice.id)
        XCTAssertTrue(first.notices.isEmpty)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: markerURL)) as? [[String: Any]])
        XCTAssertEqual(Set(try XCTUnwrap(json.first).keys), ["scope", "requestID", "conversationID", "warningAcknowledged"])
        XCTAssertEqual(json.first?["warningAcknowledged"] as? Bool, true)
        XCTAssertFalse(String(decoding: try Data(contentsOf: markerURL), as: UTF8.self).contains("PRIVATE_SYNTHETIC_CHANGE"))
        let fresh = MockAppTransport(conversationIDs: [marker.conversationID])
        let relaunched = ShellModel(transport: fresh, activeStore: FileActiveConversationStore(url: activeURL), recovery: FileRecoveryStore(url: markerURL))
        await relaunched.resume(); await relaunched.pollOutstanding()
        XCTAssertTrue(relaunched.notices.isEmpty, "Acknowledged uncertainty must not reappear on launch")
        XCTAssertEqual(relaunched.chat?.marker?.requestID, marker.requestID)
        XCTAssertFalse(try XCTUnwrap(relaunched.chat).canSend)
        await relaunched.chat?.send("Never replay or bypass the unresolved operation")
        let submissions = await fresh.submissionCount
        XCTAssertEqual(submissions, 0)
        await relaunched.createConversation()
        XCTAssertNotNil(relaunched.confirmationMessage)
    }

    func testAcknowledgedPreviousRequestStaysTrackedAndNewUncertaintyCanWarn() async throws {
        let transport = MockAppTransport(outcome: .uncertain), markers = MemoryMarkers(), store = MemoryActiveStore()
        let first = ShellModel(transport: transport, activeStore: store, recovery: markers)
        await first.createConversation(); await first.chat?.send("Synthetic old operation")
        await first.createConversation(confirmed: true)
        await first.pollOutstanding(); await first.pollOutstanding()
        let notice = try XCTUnwrap(first.notices.first)
        XCTAssertEqual(notice.message, warning)
        first.dismissNotice(notice.id)
        let relaunched = ShellModel(transport: transport, activeStore: store, recovery: markers)
        await relaunched.resume()
        XCTAssertTrue(relaunched.notices.isEmpty)
        XCTAssertEqual(markers.records.count, 1)
        await relaunched.chat?.send("A separately intended new operation")
        await relaunched.pollOutstanding(); await relaunched.pollOutstanding()
        XCTAssertEqual(relaunched.notices.count, 1)
        XCTAssertNotEqual(relaunched.notices.first?.id, notice.id)
        XCTAssertEqual(markers.records.count, 2)
    }

    func testFailedAcknowledgementWriteKeepsWarningAndOriginalRequest() async throws {
        let markers = MemoryMarkers(), transport = MockAppTransport(outcome: .uncertain)
        let model = ShellModel(transport: transport, activeStore: MemoryActiveStore(), recovery: markers)
        await model.createConversation(); await model.chat?.send("Synthetic operation")
        await model.createConversation(confirmed: true)
        await model.pollOutstanding(); await model.pollOutstanding()
        let notice = try XCTUnwrap(model.notices.first)
        let original = markers.records
        markers.failWrites = true
        model.dismissNotice(notice.id)
        XCTAssertEqual(model.notices.first?.id, notice.id, "Do not claim durable acknowledgement when its write fails")
        XCTAssertEqual(markers.records, original)
        markers.failWrites = false
        model.dismissNotice(notice.id)
        XCTAssertTrue(model.notices.isEmpty)
        XCTAssertEqual(markers.records.first?.requestID, original.first?.requestID)
    }

    func testLegacyMarkersStillReconcileAndAcknowledgementRemainsOwnerScoped() async throws {
        let id = UUID()
        let legacy = "[{\"scope\":\"owner\",\"conversationID\":\"active\",\"requestID\":\"\(id.uuidString)\"}]"
        let markers = MemoryMarkers()
        markers.records = try JSONDecoder().decode([RequestMarker].self, from: Data(legacy.utf8))
        let store = MemoryActiveStore()
        store.record = ActiveConversationRecord(scope: "owner", conversationID: "active", creation: nil)
        let provider = MockAppTransport(conversationIDs: ["active"])
        let model = ShellModel(transport: provider, activeStore: store, recovery: markers, scope: "owner")
        await model.resume()
        let notice = try XCTUnwrap(model.notices.first)
        model.dismissNotice(notice.id)
        let foreign = ShellModel(transport: provider, activeStore: store, recovery: markers, scope: "other")
        await foreign.resume()
        XCTAssertTrue(foreign.notices.isEmpty)
        XCTAssertNil(foreign.chat)
        XCTAssertEqual(markers.records.first?.requestID, id)
        let again = ShellModel(transport: provider, activeStore: store, recovery: markers, scope: "owner")
        await again.resume()
        XCTAssertTrue(again.notices.isEmpty)
        XCTAssertEqual(again.outstandingIDs, [id])
    }

    func testUncertainCreationAcknowledgementSurvivesRelaunchAndNeverCreatesAgain() async throws {
        let store = MemoryActiveStore(), transport = UncertainCreationPresentationTransport()
        let model = ShellModel(transport: transport, activeStore: store, recovery: MemoryMarkers())
        await model.createConversation()
        let id = try XCTUnwrap(store.record?.creation?.requestID)
        let notice = try XCTUnwrap(model.notices.first)
        XCTAssertEqual(notice.message, warning)
        model.dismissNotice(notice.id)
        let again = ShellModel(transport: transport, activeStore: store, recovery: MemoryMarkers())
        await again.resume(); await again.pollOutstanding()
        await again.createConversation()
        XCTAssertTrue(again.notices.isEmpty)
        XCTAssertEqual(store.record?.creation?.requestID, id)
        XCTAssertFalse(again.canCreateConversation)
        let creates = await transport.creates
        XCTAssertEqual(creates, 1)
    }

    func testVerifiedPreviousCompletionDoesNotProduceRequestManagementNotice() async throws {
        let transport = MockAppTransport(), markers = MemoryMarkers()
        let model = ShellModel(transport: transport, activeStore: MemoryActiveStore(), recovery: markers)
        await model.createConversation(); await model.chat?.send("Synthetic old operation")
        let old = try XCTUnwrap(model.chat)
        await model.createConversation(confirmed: true)
        await model.pollOutstanding(); await model.pollOutstanding()
        XCTAssertEqual(old.execution?.state, .completed)
        XCTAssertTrue(markers.records.isEmpty)
        XCTAssertTrue(model.notices.isEmpty)
        XCTAssertTrue(try XCTUnwrap(model.chat).messages.isEmpty)
    }

    func testAcknowledgingCreationWhileLookupWaitsDoesNotRejectItsVerifiedBinding() async throws {
        let store = MemoryActiveStore(), transport = DelayedCreationPresentationTransport()
        let model = ShellModel(transport: transport, activeStore: store, recovery: MemoryMarkers())
        await model.createConversation()
        let notice = try XCTUnwrap(model.notices.first)
        let lookup = Task { await model.resume() }
        for _ in 0..<1000 { if await transport.waiting { break }; await Task.yield() }
        let waiting = await transport.waiting
        XCTAssertTrue(waiting)
        model.dismissNotice(notice.id)
        await transport.release()
        await lookup.value
        XCTAssertEqual(model.selectedConversation?.id, "verified-target")
        XCTAssertNil(store.record?.creation)
        XCTAssertTrue(model.notices.isEmpty)
        XCTAssertTrue(model.canCreateConversation)
    }

    func testCreationAcknowledgementWriteFailureDoesNotHideWarning() async throws {
        let store = MemoryActiveStore(), transport = UncertainCreationPresentationTransport()
        let model = ShellModel(transport: transport, activeStore: store, recovery: MemoryMarkers())
        await model.createConversation()
        let notice = try XCTUnwrap(model.notices.first), original = store.record?.creation
        store.failWrites = true
        model.dismissNotice(notice.id)
        XCTAssertEqual(model.notices.first?.id, notice.id)
        XCTAssertEqual(store.record?.creation, original)
        store.failWrites = false
        model.dismissNotice(notice.id)
        XCTAssertTrue(model.notices.isEmpty)
        XCTAssertEqual(store.record?.creation?.requestID, original?.requestID)
    }
}

private actor UncertainCreationPresentationTransport: AppTransport {
    var creates = 0
    func createConversation(requestID: UUID, previousConversationID: String?, acknowledgeOutstanding: Bool) async throws -> ConversationCreation {
        creates += 1
        throw AppFailure.unavailable
    }
    func lookupCreation(requestID: UUID) async throws -> ConversationCreation? { nil }
}

private actor DelayedCreationPresentationTransport: AppTransport {
    var waiting = false
    var intent: UUID?
    var continuation: CheckedContinuation<ConversationCreation?, Never>?
    func createConversation(requestID: UUID, previousConversationID: String?, acknowledgeOutstanding: Bool) async throws -> ConversationCreation {
        intent = requestID
        throw AppFailure.unavailable
    }
    func lookupCreation(requestID: UUID) async throws -> ConversationCreation? {
        waiting = true
        return await withCheckedContinuation { continuation = $0 }
    }
    func validate(conversationID: String) async throws -> Bool { conversationID == "verified-target" }
    func release() {
        continuation?.resume(returning: ConversationCreation(requestID: intent!, state: .completed, conversationID: "verified-target"))
        continuation = nil
    }
}
