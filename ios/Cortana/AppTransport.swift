import Foundation

struct Conversation: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let title: String
}

protocol AppTransport: Sendable {
    func listConversations() async throws -> [Conversation]
    func createConversation() async throws -> Conversation
}

// Synthetic, in-memory data only. No URLSession, credentials or persistence.
actor MockAppTransport: AppTransport {
    private var conversations: [Conversation]

    init(seed: [Conversation] = [
        Conversation(id: "sample-afternoon", title: "Afternoon schedule"),
        Conversation(id: "sample-friday", title: "Friday preparation")
    ]) {
        conversations = seed
    }

    func listConversations() async throws -> [Conversation] {
        conversations
    }

    func createConversation() async throws -> Conversation {
        let conversation = Conversation(id: UUID().uuidString, title: "New conversation")
        conversations.insert(conversation, at: 0)
        return conversation
    }
}
