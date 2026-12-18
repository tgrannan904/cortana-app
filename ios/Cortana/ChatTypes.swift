import Foundation

enum AppFailure: Error { case unavailable, invalidInput, archived, busy, conflict, unauthorized }
enum ExecutionState: String, Codable, Sendable { case pending, running, completed, failed, uncertain }
struct ChatMessage: Identifiable, Equatable, Sendable {
    enum Role: String, Sendable { case user, assistant }
    let id: String
    let conversationID: String
    let role: Role
    let content: String
    var sequence: Int = 0
}
struct Execution: Equatable, Sendable {
    let requestID: UUID
    let conversationID: String
    var state: ExecutionState
}
struct Page<Item: Equatable & Sendable>: Equatable, Sendable {
    let items: [Item]
    let nextCursor: String?
}
struct RequestMarker: Codable, Equatable, Sendable {
    let requestID: UUID
    let conversationID: String
    let scope: String
}
