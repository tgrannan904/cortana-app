import Observation

@MainActor @Observable
final class ShellModel {
    private(set) var conversations: [Conversation] = []
    private(set) var selectedConversation: Conversation?
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    private let transport: any AppTransport

    init(transport: any AppTransport) {
        self.transport = transport
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            conversations = try await transport.listConversations()
            selectedConversation = conversations.first
        } catch {
            errorMessage = "Could not load preview conversations. Try again."
        }
    }

    func createConversation() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let conversation = try await transport.createConversation()
            conversations.insert(conversation, at: 0)
            selectedConversation = conversation
        } catch {
            errorMessage = "Could not create a preview conversation. Try again."
        }
    }

    func openConversation(id: String) {
        guard let conversation = conversations.first(where: { $0.id == id }) else {
            errorMessage = "This preview conversation is unavailable."
            return
        }
        selectedConversation = conversation
        errorMessage = nil
    }
}
