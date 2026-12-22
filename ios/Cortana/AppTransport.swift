import Foundation

struct Conversation: Equatable, Identifiable, Sendable {
    let id: String
}

protocol AppTransport: Sendable {
    func createConversation(requestID: UUID, previousConversationID: String?, acknowledgeOutstanding: Bool) async throws -> ConversationCreation
    func validate(conversationID: String) async throws -> Bool
    func lookupCreation(requestID: UUID) async throws -> ConversationCreation?
    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution
    func lookup(conversationID: String, requestID: UUID) async throws -> Execution?
}

extension AppTransport {
    func createConversation(requestID: UUID, previousConversationID: String?, acknowledgeOutstanding: Bool) async throws -> ConversationCreation { throw AppFailure.unavailable }
    func validate(conversationID: String) async throws -> Bool { throw AppFailure.unavailable }
    func lookupCreation(requestID: UUID) async throws -> ConversationCreation? { throw AppFailure.unavailable }
    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution { throw AppFailure.unavailable }
    func lookup(conversationID: String, requestID: UUID) async throws -> Execution? { throw AppFailure.unavailable }
}

// Synthetic operation results in RAM only. No network, transcript reader or persistence.
actor MockAppTransport: AppTransport {
    private var creations: [UUID: ConversationCreation] = [:]
    private var creationInputs: [UUID: CreationIntent] = [:]
    private let available: Bool
    private var conversationIDs: Set<String>
    private(set) var submissionCount = 0
    private var executions: [UUID: Execution] = [:]
    private var payloads: [UUID: String] = [:]
    private var polls: [UUID: Int] = [:]
    private let outcome: ExecutionState
    private let loseAcknowledgement: Bool
    private let response: AssistantResponse

    init(conversationIDs: Set<String> = [], available: Bool = true, outcome: ExecutionState = .completed,
         loseAcknowledgement: Bool = false,
         response: AssistantResponse = .complete(["This is a synthetic preview reply. No production agent was called."])) {
        self.conversationIDs = conversationIDs
        self.available = available
        self.outcome = outcome
        self.loseAcknowledgement = loseAcknowledgement
        self.response = response
    }

    func validate(conversationID: String) async throws -> Bool { available && conversationIDs.contains(conversationID) }
    func lookupCreation(requestID: UUID) async throws -> ConversationCreation? { creations[requestID] }
    func createConversation(requestID: UUID, previousConversationID: String?, acknowledgeOutstanding: Bool) async throws -> ConversationCreation {
        let intent = CreationIntent(requestID: requestID, previousConversationID: previousConversationID, acknowledgeOutstanding: acknowledgeOutstanding)
        if let existing = creations[requestID] {
            guard creationInputs[requestID] == intent else { throw AppFailure.conflict }
            return existing
        }
        guard !executions.values.contains(where: { [.pending, .running, .uncertain].contains($0.state) }) || acknowledgeOutstanding else { throw AppFailure.busy }
        let id = UUID().uuidString
        conversationIDs.insert(id)
        let result = ConversationCreation(requestID: requestID, state: .completed, conversationID: id)
        creations[requestID] = result; creationInputs[requestID] = intent
        return result
    }

    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution {
        submissionCount += 1
        if let existing = executions[requestID] {
            guard existing.conversationID == conversationID, payloads[requestID] == content else { throw AppFailure.conflict }
            return existing
        }
        guard conversationIDs.contains(conversationID), !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              content.utf8.count <= 16_000 else { throw AppFailure.invalidInput }
        guard !executions.values.contains(where: { $0.conversationID == conversationID && [.pending, .running, .uncertain].contains($0.state) }) else { throw AppFailure.busy }
        let execution = Execution(requestID: requestID, conversationID: conversationID, state: .pending)
        executions[requestID] = execution
        payloads[requestID] = content // Existing fake's exact-identity binding; never persisted.
        if loseAcknowledgement { throw AppFailure.unavailable }
        return execution
    }

    func lookup(conversationID: String, requestID: UUID) async throws -> Execution? {
        guard var execution = executions[requestID], execution.conversationID == conversationID else { return nil }
        if [.pending, .running].contains(execution.state) {
            polls[requestID, default: 0] += 1
            execution.state = polls[requestID, default: 0] == 1 ? .running : outcome
            if execution.state == .completed { execution.response = response }
            executions[requestID] = execution
        }
        return execution
    }
}
