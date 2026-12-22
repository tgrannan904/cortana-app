import Foundation

enum AppFailure: Error { case unavailable, invalidInput, busy, conflict, unauthorized }
enum ExecutionState: String, Codable, Sendable { case pending, running, completed, failed, uncertain }
struct ChatMessage: Identifiable, Equatable, Sendable {
    enum Role: String, Sendable { case user, assistant }
    let id: String
    let conversationID: String
    let role: Role
    let content: String
}
// Only complete visible response parts may become chat rows; bounded snapshots are incomplete.
enum AssistantResponse: Equatable, Sendable {
    case unavailable
    case incomplete
    case complete([String])
}
struct Execution: Equatable, Sendable {
    let requestID: UUID
    let conversationID: String
    var state: ExecutionState
    var response: AssistantResponse = .unavailable
}
struct RequestMarker: Codable, Equatable, Sendable {
    let requestID: UUID
    let conversationID: String
    let scope: String
    var warningAcknowledged: Bool? = nil // Absent in legacy records; never stores content.
}

struct ConversationCreation: Equatable, Sendable {
    let requestID: UUID
    let state: ExecutionState
    let conversationID: String?
}

struct OperationNotice: Identifiable, Equatable, Sendable {
    enum Kind: String, Sendable { case completed, unavailable, failed, uncertain }
    let id: UUID
    let kind: Kind
    var message: String {
        switch kind {
        case .completed: "Previous request finished. Its response belongs to the previous chat."
        case .unavailable: "Request finished. The original response is unavailable."
        case .failed: "Previous request failed. Earlier changes may still have occurred."
        case .uncertain: "I couldn't confirm your request. If you asked me to make a change, please verify it before trying again."
        }
    }
}
