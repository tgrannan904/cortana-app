import Foundation

@MainActor
protocol RequestRecoveryStoring {
    func markers(scope: String) throws -> [RequestMarker]
    func load(scope: String, conversationID: String) throws -> RequestMarker?
    func save(_ marker: RequestMarker) throws
    func remove(scope: String, conversationID: String) throws
}

// Atomic, device-protected non-content metadata. Never stores a draft or transcript.
@MainActor
final class FileRecoveryStore: RequestRecoveryStoring {
    private let url: URL
    init(url: URL = URL.applicationSupportDirectory.appendingPathComponent("Cortana/requests.json")) {
        self.url = url
    }
    private func records() throws -> [RequestMarker] {
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        return try JSONDecoder().decode([RequestMarker].self, from: Data(contentsOf: url))
    }
    private func write(_ records: [RequestMarker]) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(records).write(to: url, options: [.atomic, .completeFileProtection])
    }
    func markers(scope: String) throws -> [RequestMarker] { try records().filter { $0.scope == scope } }
    func load(scope: String, conversationID: String) throws -> RequestMarker? {
        try records().first { $0.scope == scope && $0.conversationID == conversationID }
    }
    func save(_ marker: RequestMarker) throws {
        var updated = try records().filter { $0.scope != marker.scope || $0.conversationID != marker.conversationID }
        updated.append(marker)
        try write(updated)
    }
    func remove(scope: String, conversationID: String) throws {
        try write(records().filter { $0.scope != scope || $0.conversationID != conversationID })
    }
}
