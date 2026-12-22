import SwiftUI

@main
struct CortanaApp: App {
    private let transport: MockAppTransport
    private let credentialStore: KeychainCredentialStore
    private let activeStore: FileActiveConversationStore
    private let recovery: FileRecoveryStore
    private let initialConversation: Conversation?
    private let initialMessages: [ChatMessage]
    private let testColorScheme: ColorScheme?

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--ui-testing") {
            // Test-only dependency injection. Never compiled into the Release startup path.
            let store = KeychainCredentialStore(service: "local.cortana.ui-tests")
            let preserve = ProcessInfo.processInfo.arguments.contains("--ui-preserve-state")
            if !preserve { try? store.remove() }
            credentialStore = store
            let directory = URL.applicationSupportDirectory.appendingPathComponent("CortanaUITests")
            if !preserve && FileManager.default.fileExists(atPath: directory.path) { try? FileManager.default.removeItem(at: directory) }
            activeStore = FileActiveConversationStore(url: directory.appendingPathComponent("active.json"))
            recovery = FileRecoveryStore(url: directory.appendingPathComponent("requests.json"))
            let environment = ProcessInfo.processInfo.environment
            let fixture = environment["CORTANA_UI_FIXTURE"].flatMap { $0.data(using: .utf8) }
                .flatMap { try? JSONDecoder().decode(UITestFixture.self, from: $0) }
            initialConversation = fixture.map { Conversation(id: $0.conversationID) }
            initialMessages = fixture.map { fixture in
                fixture.messages.compactMap { item -> ChatMessage? in
                    guard let role = ChatMessage.Role(rawValue: item.role) else { return nil }
                    return ChatMessage(id: item.id, conversationID: fixture.conversationID,
                                       role: role, content: item.content)
                }
            } ?? []
            let savedID = try? activeStore.load(scope: "local-preview-owner-v1")?.conversationID
            transport = MockAppTransport(conversationIDs: Set(initialConversation.map { [$0.id] } ?? savedID.map { [$0] } ?? []),
                available: environment["CORTANA_UI_UNAVAILABLE"] != "1",
                outcome: ExecutionState(rawValue: environment["CORTANA_UI_OUTCOME"] ?? "") ?? .completed,
                response: environment["CORTANA_UI_RESPONSE_UNAVAILABLE"] == "1" ? .unavailable : .complete(["This is a synthetic preview reply. No production agent was called."]))
            testColorScheme = environment["CORTANA_UI_DARK"] == "1" ? .dark : .light
            return
        }
        #endif
        // Empty local preview only: no sample messages and no network client.
        activeStore = FileActiveConversationStore()
        let savedID = try? activeStore.load(scope: "local-preview-owner-v1")?.conversationID
        transport = MockAppTransport(conversationIDs: Set(savedID.map { [$0] } ?? []))
        initialConversation = nil
        initialMessages = []
        testColorScheme = nil
        credentialStore = KeychainCredentialStore()
        recovery = FileRecoveryStore()
    }

    var body: some Scene {
        WindowGroup {
            ShellView(transport: transport, recovery: recovery, credentialStore: credentialStore,
                      initialConversation: initialConversation, initialMessages: initialMessages, activeStore: activeStore)
                .preferredColorScheme(testColorScheme)
        }
    }
}

#if DEBUG
private struct UITestFixture: Decodable {
    let conversationID: String
    let messages: [Message]
    struct Message: Decodable {
        let id: String
        let role: String
        let content: String
    }
}
#endif
