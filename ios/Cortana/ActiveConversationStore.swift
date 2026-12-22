import Foundation

struct CreationIntent: Codable, Equatable, Sendable {
    let requestID: UUID
    let previousConversationID: String?
    let acknowledgeOutstanding: Bool
    var warningAcknowledged: Bool? = nil
}
struct ActiveConversationRecord: Codable, Equatable, Sendable {
    let scope: String
    var conversationID: String?
    var creation: CreationIntent?
}
@MainActor
protocol ActiveConversationStoring {
    func load(scope: String) throws -> ActiveConversationRecord?
    func save(_ record: ActiveConversationRecord) throws
}
@MainActor
final class FileActiveConversationStore: ActiveConversationStoring {
    private let url: URL
    init(url: URL = URL.applicationSupportDirectory.appendingPathComponent("Cortana/active.json")) { self.url = url }
    func load(scope: String) throws -> ActiveConversationRecord? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        let record = try JSONDecoder().decode(ActiveConversationRecord.self, from: Data(contentsOf: url))
        return record.scope == scope ? record : nil
    }
    func save(_ record: ActiveConversationRecord) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(record).write(to: url, options: [.atomic, .completeFileProtection])
    }
}
