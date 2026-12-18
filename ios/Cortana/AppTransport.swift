import Foundation

struct Conversation: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let title: String
}

protocol AppTransport: Sendable {
    func listConversations() async throws -> [Conversation]
    func createConversation() async throws -> Conversation
    func messages(conversationID: String, cursor: String?, limit: Int) async throws -> Page<ChatMessage>
    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution
    func lookup(conversationID: String, requestID: UUID) async throws -> Execution?
}

extension AppTransport {
    func messages(conversationID: String, cursor: String?, limit: Int) async throws -> Page<ChatMessage> { throw AppFailure.unavailable }
    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution { throw AppFailure.unavailable }
    func lookup(conversationID: String, requestID: UUID) async throws -> Execution? { throw AppFailure.unavailable }
}

// Synthetic, in-memory data only. No URLSession, credentials or persistence.
actor MockAppTransport: AppTransport {
    private var conversations: [Conversation]
    private(set) var submissionCount = 0
    private var history: [String: [ChatMessage]] = [:]
    private var executions: [UUID: Execution] = [:]
    private var payloads: [UUID: String] = [:]
    private var polls: [UUID: Int] = [:]
    private let outcome: ExecutionState
    private let loseAcknowledgement: Bool

    init(seed: [Conversation] = [
        Conversation(id: "sample-afternoon", title: "Afternoon schedule"),
        Conversation(id: "sample-friday", title: "Friday preparation")
    ], outcome: ExecutionState = .completed, loseAcknowledgement: Bool = false) {
        conversations = seed
        self.outcome = outcome
        self.loseAcknowledgement = loseAcknowledgement
        for conversation in seed {
            if conversation.id == "sample-afternoon" {
                history[conversation.id] = [
                    ChatMessage(id: "sample-user", conversationID: conversation.id, role: .user, content: "What does my afternoon look like?"),
                    ChatMessage(id: "sample-assistant", conversationID: conversation.id, role: .assistant, content: "A fairly open afternoon.\n\n2:00 PM — Project check-in · Work · 30 min\n4:30 PM — Family appointment · Family · 1 hour\n\nSample data only. Your work calendar snapshot may not reflect recent changes.")
                ]
            } else if conversation.id == "sample-friday" {
                history[conversation.id] = [ChatMessage(id: "sample-friday-message", conversationID: conversation.id, role: .assistant, content: "Let’s review your calendar, identify conflicts and prepare a short checklist.")]
            }
        }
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


extension MockAppTransport {
    func messages(conversationID: String, cursor: String?, limit: Int) async throws -> Page<ChatMessage> {
        guard conversations.contains(where: { $0.id == conversationID }), cursor == nil, (1...50).contains(limit) else { throw AppFailure.invalidInput }
        return Page(items: Array((history[conversationID] ?? []).prefix(limit)), nextCursor: nil)
    }

    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution {
        submissionCount += 1
        if let existing = executions[requestID] {
            guard existing.conversationID == conversationID, payloads[requestID] == content else { throw AppFailure.conflict }
            return existing
        }
        guard conversations.contains(where: { $0.id == conversationID }), !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, content.utf8.count <= 16_000 else { throw AppFailure.invalidInput }
        guard !executions.values.contains(where: { $0.conversationID == conversationID && [.pending, .running, .uncertain].contains($0.state) }) else { throw AppFailure.busy }
        let execution = Execution(requestID: requestID, conversationID: conversationID, state: .pending)
        executions[requestID] = execution
        payloads[requestID] = content
        history[conversationID, default: []].append(ChatMessage(id: UUID().uuidString, conversationID: conversationID, role: .user, content: content))
        if loseAcknowledgement { throw AppFailure.unavailable }
        return execution
    }

    func lookup(conversationID: String, requestID: UUID) async throws -> Execution? {
        guard var execution = executions[requestID], execution.conversationID == conversationID else { return nil }
        if [.pending, .running].contains(execution.state) {
            polls[requestID, default: 0] += 1
            execution.state = polls[requestID, default: 0] == 1 ? .running : outcome
            executions[requestID] = execution
            if execution.state == .completed {
                history[conversationID, default: []].append(ChatMessage(id: UUID().uuidString, conversationID: conversationID, role: .assistant, content: "This is a synthetic preview reply. No production agent was called."))
            }
        }
        return execution
    }
}
