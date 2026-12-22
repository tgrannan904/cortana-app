import XCTest
import Security
import UIKit
@testable import Cortana

@MainActor
final class CredentialTests: XCTestCase {
    func testKeychainRotatesAndRemovesDeviceOnlyUnlockedNonSyncingCredential() throws {
        let service = "cortana.tests." + UUID().uuidString
        let store = KeychainCredentialStore(service: service)
        defer { try? store.remove() }
        XCTAssertNil(try store.read())
        let first = UUID().uuidString + UUID().uuidString
        let replacement = UUID().uuidString + UUID().uuidString
        try store.save(first)
        XCTAssertEqual(try KeychainCredentialStore(service: service).read(), first)
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                    kSecAttrService as String: service, kSecAttrAccount as String: "owner",
                                    kSecReturnAttributes as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var result: CFTypeRef?
        XCTAssertEqual(SecItemCopyMatching(query as CFDictionary, &result), errSecSuccess)
        let attributes = try XCTUnwrap(result as? [String: Any])
        XCTAssertEqual(attributes[kSecAttrAccessible as String] as? String, kSecAttrAccessibleWhenUnlockedThisDeviceOnly as String)
        XCTAssertNotEqual(attributes[kSecAttrSynchronizable as String] as? Bool, true)
        try store.save(replacement)
        XCTAssertEqual(try store.read(), replacement)
        try store.remove()
        XCTAssertNil(try store.read())
    }

    func testSettingsNeverEchoCredentialAndClearsDraftAfterSave() {
        let store = FakeCredentials()
        var saved = false
        let model = CredentialsModel(store: store, onSaved: { saved = true })
        let token = UUID().uuidString + UUID().uuidString
        model.draft = token
        model.save()
        XCTAssertTrue(model.hasCredential)
        XCTAssertTrue(saved)
        XCTAssertEqual(model.draft, "")
        XCTAssertFalse(model.statusMessage.contains(token))
        XCTAssertNil(model.errorMessage)
    }

    func testRemovalClearsDraftAndCallsLocalAccessInvalidation() {
        let store = FakeCredentials()
        store.value = UUID().uuidString
        var removed = false
        let model = CredentialsModel(store: store, onRemoved: { removed = true })
        model.reload()
        XCTAssertTrue(model.hasCredential)
        model.draft = "Unsubmitted draft"
        model.remove()
        XCTAssertFalse(model.hasCredential)
        XCTAssertTrue(removed)
        XCTAssertEqual(model.draft, "")
        XCTAssertNil(store.value)
        XCTAssertTrue(model.statusMessage.contains("revocation"))
    }

    func testInvalidCredentialInputDoesNotReachStorage() {
        let store = FakeCredentials()
        let model = CredentialsModel(store: store)
        for invalid in ["", " \n", "embedded space", "bad\u{0}value", String(repeating: "x", count: 4097)] {
            model.draft = invalid
            model.save()
            XCTAssertNil(store.value)
            XCTAssertNotNil(model.errorMessage)
        }
    }

    func testStorageFailurePreservesExistingCredentialAndDoesNotClaimRemoval() {
        let store = FakeCredentials()
        let original = UUID().uuidString
        store.value = original
        let model = CredentialsModel(store: store)
        model.reload()
        store.failing = true
        model.draft = UUID().uuidString
        model.save()
        XCTAssertEqual(store.value, original)
        XCTAssertNotNil(model.errorMessage)
        model.remove()
        XCTAssertTrue(model.hasCredential)
        XCTAssertEqual(store.value, original)
        XCTAssertNotNil(model.errorMessage)
    }

    func testPrivacyCoverIsOpaqueAndFollowsNativeLifecycleNotifications() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        let coordinator = PrivacyShieldCoordinator()
        coordinator.attach(to: window)
        defer { coordinator.stop() }
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        XCTAssertTrue(coordinator.isCovering)
        XCTAssertTrue(coordinator.cover.isOpaque)
        XCTAssertTrue(window.subviews.last === coordinator.cover)
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        XCTAssertFalse(coordinator.isCovering)
    }

    func testAuthenticationFailureOnSubmitClearsVisibleMessagesAndBlocksFurtherAccess() async {
        let transport = RevocableTransport()
        var invalidated = false
        let state = ChatState(conversationID: "current", transport: transport, recovery: MemoryMarkers(), scope: "auth", onAuthorizationFailure: { invalidated = true })
        await state.send("Visible current request")
        await state.poll()
        await state.poll()
        XCTAssertFalse(state.messages.isEmpty)
        await transport.revoke()
        await state.send("Do not allow access")
        XCTAssertTrue(state.messages.isEmpty)
        XCTAssertNil(state.execution)
        XCTAssertFalse(state.canSend)
        XCTAssertTrue(invalidated)
    }

    func testAuthenticationFailureOnResumeClearsCurrentDisplayAndRetainsPendingIdentity() async throws {
        let transport = RevocableTransport()
        let markers = MemoryMarkers()
        let state = ChatState(conversationID: "current", transport: transport, recovery: markers, scope: "auth")
        await state.send("Visible pending request")
        XCTAssertFalse(state.messages.isEmpty)
        let marker = try XCTUnwrap(state.marker)
        await transport.revoke()
        await state.resume()
        XCTAssertTrue(state.messages.isEmpty)
        XCTAssertFalse(state.canSend)
        XCTAssertEqual(try markers.load(scope: "auth", conversationID: "current"), marker)
    }

    func testAccessInvalidationClearsAllRegisteredDisplaysButRetainsRequestIdentity() async throws {
        let access = PreviewAccess()
        let server = MockAppTransport(conversationIDs: ["one"])
        let store = MemoryMarkers()
        let model = ShellModel(transport: server, recovery: MemoryMarkers())
        access.register(model)
        await model.createConversation()
        let state = ChatState(conversationID: "one", transport: server, recovery: store, scope: "scope", access: access)
        await state.send("Accepted before local credential removal")
        XCTAssertFalse(state.messages.isEmpty)
        let marker = try store.load(scope: "scope", conversationID: "one")
        access.block()
        XCTAssertTrue(access.blocked)
        XCTAssertNil(model.selectedConversation)
        XCTAssertTrue(state.messages.isEmpty)
        XCTAssertFalse(state.canSend)
        XCTAssertEqual(try store.load(scope: "scope", conversationID: "one"), marker)
    }

    func testLateCreateResponseCannotRepopulateDisplayAfterCredentialRemoval() async {
        let server = SuspendedCreateTransport()
        let model = ShellModel(transport: server, recovery: MemoryMarkers())
        let access = PreviewAccess()
        access.register(model)
        let task = Task { await model.createConversation() }
        for _ in 0..<100 { if await server.waiting { break }; await Task.yield() }
        access.block()
        await server.release()
        await task.value
        XCTAssertNil(model.selectedConversation)
    }

    func testGoodMorningUsesTheOrdinaryMockMessagePath() async {
        let server = MockAppTransport(conversationIDs: ["one"])
        let state = ChatState(conversationID: "one", transport: server, recovery: MemoryMarkers(), scope: "quick")
        await state.goodMorning()
        XCTAssertEqual(state.messages.first?.content, "Good morning")
        XCTAssertEqual(state.execution?.state, .pending)
        let count = await server.submissionCount
        XCTAssertEqual(count, 1)
    }
}

@MainActor
private final class FakeCredentials: CredentialStoring {
    var value: String?
    var failing = false
    func read() throws -> String? { value }
    func save(_ value: String) throws { if failing { throw AppFailure.unavailable }; self.value = value }
    func remove() throws { if failing { throw AppFailure.unavailable }; value = nil }
}

private actor RevocableTransport: AppTransport {
    let base = MockAppTransport(conversationIDs: ["current"])
    var revoked = false
    func revoke() { revoked = true }
    func createConversation(requestID: UUID, previousConversationID: String?, acknowledgeOutstanding: Bool) async throws -> ConversationCreation { try await base.createConversation(requestID: requestID, previousConversationID: previousConversationID, acknowledgeOutstanding: acknowledgeOutstanding) }
    func lookup(conversationID: String, requestID: UUID) async throws -> Execution? {
        if revoked { throw AppFailure.unauthorized }
        return try await base.lookup(conversationID: conversationID, requestID: requestID)
    }
    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution {
        if revoked { throw AppFailure.unauthorized }
        return try await base.submit(conversationID: conversationID, requestID: requestID, content: content)
    }
}

private actor SuspendedCreateTransport: AppTransport {
    var waiting = false
    private var continuation: CheckedContinuation<ConversationCreation, Error>?
    private var requestID: UUID?
    func createConversation(requestID: UUID, previousConversationID: String?, acknowledgeOutstanding: Bool) async throws -> ConversationCreation {
        self.requestID = requestID
        waiting = true
        return try await withCheckedThrowingContinuation { continuation = $0 }
    }
    func release() { continuation?.resume(returning: ConversationCreation(requestID: requestID!, state: .completed, conversationID: "late")); continuation = nil }
}
