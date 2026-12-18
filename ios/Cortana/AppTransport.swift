import Foundation

struct Conversation: Codable, Equatable, Identifiable, Sendable {
    let id: String
    var title: String
    var archived = false
}

protocol AppTransport: Sendable {
    func conversationPage(archived: Bool, cursor: String?, limit: Int) async throws -> Page<Conversation>
    func updateConversation(id: String, title: String?, archived: Bool?) async throws -> Conversation
    func listConversations() async throws -> [Conversation]
    func createConversation() async throws -> Conversation
    func messages(conversationID: String, cursor: String?, limit: Int) async throws -> Page<ChatMessage>
    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution
    func lookup(conversationID: String, requestID: UUID) async throws -> Execution?
}

extension AppTransport {
    func conversationPage(archived: Bool, cursor: String?, limit: Int) async throws -> Page<Conversation> {
        guard cursor == nil, (1...50).contains(limit) else { throw AppFailure.invalidInput }
        return Page(items: Array(try await listConversations().filter { $0.archived == archived }.prefix(limit)), nextCursor: nil)
    }
    func updateConversation(id: String, title: String?, archived: Bool?) async throws -> Conversation { throw AppFailure.unavailable }
    func messages(conversationID: String, cursor: String?, limit: Int) async throws -> Page<ChatMessage> { throw AppFailure.unavailable }
    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution { throw AppFailure.unavailable }
    func lookup(conversationID: String, requestID: UUID) async throws -> Execution? { throw AppFailure.unavailable }
}

// Synthetic, in-memory data only. No URLSession, credentials or persistence.
actor MockAppTransport: AppTransport {
    private var conversations: [Conversation]
    private(set) var submissionCount = 0
    private var listCursors: [String: MockSnapshot<Conversation>] = [:]
    private var messageCursors: [String: MockSnapshot<ChatMessage>] = [:]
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
                    ChatMessage(id: "sample-user", conversationID: conversation.id, role: .user, content: "What does my afternoon look like?", sequence: 1),
                    ChatMessage(id: "sample-assistant", conversationID: conversation.id, role: .assistant, content: "## A fairly open afternoon.\n\nHere is your **sample** calendar:\n\n| Time | Event |\n| --- | --- |\n| 2:00 PM | Project check-in · Work · 30 min |\n| 4:30 PM | Family appointment · Family · 1 hour |\n\n> Sample data only. Your work calendar snapshot may not reflect recent changes.\n\n[Example details](https://example.com/preview)", sequence: 2)
                ]
            } else if conversation.id == "sample-friday" {
                history[conversation.id] = [ChatMessage(id: "sample-friday-message", conversationID: conversation.id, role: .assistant, content: "Let’s review your calendar, identify conflicts and prepare a short checklist.", sequence: 1)]
            }
        }
    }

    func listConversations() async throws -> [Conversation] {
        conversations.filter { !$0.archived }
    }

    func createConversation() async throws -> Conversation {
        let conversation = Conversation(id: UUID().uuidString, title: "New conversation")
        conversations.insert(conversation, at: 0)
        return conversation
    }
}


extension MockAppTransport {
    func messages(conversationID: String, cursor: String?, limit: Int) async throws -> Page<ChatMessage> {
        guard conversations.contains(where: { $0.id == conversationID }) else { throw AppFailure.invalidInput }
        return try mockPage(items: Array((history[conversationID] ?? []).reversed()), scope: "messages:" + conversationID, cursor: cursor, limit: limit, cache: &messageCursors)
    }

    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution {
        submissionCount += 1
        if let existing = executions[requestID] {
            guard existing.conversationID == conversationID, payloads[requestID] == content else { throw AppFailure.conflict }
            return existing
        }
        guard conversations.contains(where: { $0.id == conversationID }), !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, content.utf8.count <= 16_000 else { throw AppFailure.invalidInput }
        guard conversations.first(where: { $0.id == conversationID })?.archived == false else { throw AppFailure.archived }
        guard !executions.values.contains(where: { $0.conversationID == conversationID && [.pending, .running, .uncertain].contains($0.state) }) else { throw AppFailure.busy }
        let execution = Execution(requestID: requestID, conversationID: conversationID, state: .pending)
        executions[requestID] = execution
        payloads[requestID] = content
        history[conversationID, default: []].append(ChatMessage(id: UUID().uuidString, conversationID: conversationID, role: .user, content: content, sequence: (history[conversationID]?.count ?? 0) + 1))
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
                history[conversationID, default: []].append(ChatMessage(id: UUID().uuidString, conversationID: conversationID, role: .assistant, content: "This is a synthetic preview reply. No production agent was called.", sequence: (history[conversationID]?.count ?? 0) + 1))
            }
        }
        return execution
    }
}


extension MockAppTransport {
    func conversationPage(archived: Bool, cursor: String?, limit: Int) async throws -> Page<Conversation> {
        try mockPage(items: conversations.filter { $0.archived == archived }, scope: "conversations:" + String(archived), cursor: cursor, limit: limit, cache: &listCursors)
    }

    func updateConversation(id: String, title: String?, archived: Bool?) async throws -> Conversation {
        guard let index = conversations.firstIndex(where: { $0.id == id }) else { throw AppFailure.invalidInput }
        if let title {
            guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  title.unicodeScalars.count <= 80,
                  !title.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) else { throw AppFailure.invalidInput }
            conversations[index].title = title
        }
        if let archived { conversations[index].archived = archived }
        return conversations[index]
    }
}

private struct MockSnapshot<Item: Equatable & Sendable> {
    let scope: String
    let remaining: [Item]
    let limit: Int
    let expires: Date
}

// Small in-memory snapshot cursors for the fake server, not an OpenClaw storage layer.
private func mockPage<Item>(items: [Item], scope: String, cursor: String?, limit: Int,
                            cache: inout [String: MockSnapshot<Item>]) throws -> Page<Item> {
    guard (1...50).contains(limit) else { throw AppFailure.invalidInput }
    cache = cache.filter { $0.value.expires > Date() }
    let remaining: [Item]
    if let cursor {
        guard let snapshot = cache[cursor], snapshot.scope == scope, snapshot.limit == limit else { throw AppFailure.invalidInput }
        remaining = snapshot.remaining
    } else { remaining = items }
    let page = Array(remaining.prefix(limit))
    var next: String?
    if remaining.count > limit {
        if cache.count >= 128, let oldest = cache.min(by: { $0.value.expires < $1.value.expires })?.key { cache.removeValue(forKey: oldest) }
        let token = UUID().uuidString
        cache[token] = MockSnapshot(scope: scope, remaining: Array(remaining.dropFirst(limit)), limit: limit, expires: Date().addingTimeInterval(300))
        next = token
    }
    return Page(items: page, nextCursor: next)
}
