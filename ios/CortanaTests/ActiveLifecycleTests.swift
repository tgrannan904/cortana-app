import XCTest
@testable import Cortana

@MainActor
final class ActiveLifecycleTests: XCTestCase {
    func testActiveIDResumesWithEmptyDisplayAndNoReplacementDispatch() async throws {
        let store = MemoryActiveStore()
        store.record = ActiveConversationRecord(scope: "owner-server", conversationID: "existing", creation: nil)
        let transport = LifecycleTransport()
        let model = ShellModel(transport: transport, activeStore: store, recovery: MemoryMarkers(), scope: "owner-server")
        await model.resume()
        XCTAssertEqual(model.selectedConversation?.id, "existing")
        XCTAssertTrue(model.isContinuing)
        XCTAssertTrue(try XCTUnwrap(model.chat).messages.isEmpty)
        let creates = await transport.creates
        XCTAssertEqual(creates, 0)
    }

    func testExplicitCreationPersistsOnlyIDAndSurvivesReconstructedModelWithoutMessages() async throws {
        let store = MemoryActiveStore(), transport = LifecycleTransport()
        let first = ShellModel(transport: transport, activeStore: store, recovery: MemoryMarkers(), scope: "owner-server")
        await first.createConversation()
        let id = try XCTUnwrap(first.selectedConversation?.id)
        XCTAssertEqual(store.record?.conversationID, id)
        await first.chat?.send("PRIVATE_DISPLAY_ONLY")
        let second = ShellModel(transport: transport, activeStore: store, recovery: MemoryMarkers(), scope: "owner-server")
        await second.resume()
        XCTAssertEqual(second.selectedConversation?.id, id)
        XCTAssertTrue(try XCTUnwrap(second.chat).messages.isEmpty)
        let creates = await transport.creates
        XCTAssertEqual(creates, 1)
    }

    func testOrdinaryResumeKeepsTheSameRAMChatAndMessages() async throws {
        let store = MemoryActiveStore(), transport = LifecycleTransport()
        let model = ShellModel(transport: transport, activeStore: store, recovery: MemoryMarkers(), scope: "owner-server")
        await model.createConversation()
        let chat = try XCTUnwrap(model.chat)
        await chat.send("Stay in memory")
        await model.resume()
        XCTAssertTrue(model.chat === chat)
        XCTAssertEqual(chat.messages.first?.content, "Stay in memory")
    }

    func testUnavailableSessionRequiresConfirmationAndCancelDoesNotReplaceIt() async throws {
        let store = MemoryActiveStore()
        store.record = ActiveConversationRecord(scope: "owner-server", conversationID: "existing", creation: nil)
        let transport = LifecycleTransport(available: false)
        let model = ShellModel(transport: transport, activeStore: store, recovery: MemoryMarkers(), scope: "owner-server")
        await model.resume()
        XCTAssertTrue(model.sessionUnavailable)
        await model.createConversation()
        XCTAssertNotNil(model.confirmationMessage)
        XCTAssertEqual(model.selectedConversation?.id, "existing")
        let creates = await transport.creates
        XCTAssertEqual(creates, 0)
    }

    func testFailureToPersistCreationIntentPreventsAnyDispatch() async {
        let store = MemoryActiveStore(); store.failWrites = true
        let transport = LifecycleTransport()
        let model = ShellModel(transport: transport, activeStore: store, recovery: MemoryMarkers())
        await model.createConversation()
        let creates = await transport.creates
        XCTAssertEqual(creates, 0)
        XCTAssertNil(model.selectedConversation)
        XCTAssertNotNil(model.errorMessage)
    }

    func testCreateBeforeStartupResumeStillDisclosesUnavailableStoredContext() async {
        let store = MemoryActiveStore()
        store.record = ActiveConversationRecord(scope: "owner-server", conversationID: "existing", creation: nil)
        let transport = LifecycleTransport(available: false)
        let model = ShellModel(transport: transport, activeStore: store, recovery: MemoryMarkers(), scope: "owner-server")
        await model.createConversation()
        let creates = await transport.creates
        XCTAssertEqual(creates, 0)
        XCTAssertNotNil(model.confirmationMessage)
        XCTAssertEqual(store.record?.conversationID, "existing")
    }

    func testLostNewChatAcknowledgementRecoversOriginalIdentityWithoutResubmission() async throws {
        let store = MemoryActiveStore(), transport = LifecycleTransport(loseAcknowledgement: true)
        let first = ShellModel(transport: transport, activeStore: store, recovery: MemoryMarkers(), scope: "owner-server")
        await first.createConversation()
        let intent = try XCTUnwrap(store.record?.creation)
        let second = ShellModel(transport: transport, activeStore: store, recovery: MemoryMarkers(), scope: "owner-server")
        await second.resume()
        XCTAssertNotNil(second.selectedConversation)
        XCTAssertNil(store.record?.creation)
        let creates = await transport.creates, lookup = await transport.creationLookups
        XCTAssertEqual(creates, 1)
        XCTAssertEqual(lookup, [intent.requestID])
    }

    func testFileStoreHasOnlyScopedIDAndNonContentCreationMetadata() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("active.json")
        let record = ActiveConversationRecord(scope: "owner-server", conversationID: "opaque", creation: nil)
        let store = FileActiveConversationStore(url: url)
        try store.save(record)
        XCTAssertEqual(try store.load(scope: record.scope), record)
        XCTAssertNil(try store.load(scope: "foreign-owner-server"))
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        XCTAssertEqual(Set(object.keys), ["scope", "conversationID"])
        let protection = try FileManager.default.attributesOfItem(atPath: url.path)[.protectionKey] as? FileProtectionType
        #if targetEnvironment(simulator)
        XCTAssertTrue(protection == nil || protection == .complete, "Simulator may omit device protection metadata")
        #else
        XCTAssertEqual(protection, .complete)
        #endif
    }
}

@MainActor
final class MemoryActiveStore: ActiveConversationStoring {
    var record: ActiveConversationRecord?
    var failWrites = false
    func load(scope: String) throws -> ActiveConversationRecord? { record?.scope == scope ? record : nil }
    func save(_ record: ActiveConversationRecord) throws { if failWrites { throw AppFailure.unavailable }; self.record = record }
}

private actor LifecycleTransport: AppTransport {
    var creates = 0
    let available: Bool
    let loseAcknowledgement: Bool
    var results: [UUID: ConversationCreation] = [:]
    var creationLookups: [UUID] = []
    init(available: Bool = true, loseAcknowledgement: Bool = false) { self.available = available; self.loseAcknowledgement = loseAcknowledgement }
    func createConversation(requestID: UUID, previousConversationID: String?, acknowledgeOutstanding: Bool) async throws -> ConversationCreation {
        creates += 1
        let result = ConversationCreation(requestID: requestID, state: .completed, conversationID: UUID().uuidString)
        results[requestID] = result
        if loseAcknowledgement { throw AppFailure.unavailable }
        return result
    }
    func lookupCreation(requestID: UUID) async throws -> ConversationCreation? { creationLookups.append(requestID); return results[requestID] }
    func validate(conversationID: String) async throws -> Bool { available }
    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution {
        Execution(requestID: requestID, conversationID: conversationID, state: .pending)
    }
}
