import Foundation
import Observation

@MainActor @Observable
final class ChatState: PrivateDisplayClearing {
    var isArchived = false
    private(set) var nextCursor: String?
    private(set) var messages: [ChatMessage] = []
    private(set) var execution: Execution?
    private(set) var unresolved = false
    private(set) var errorMessage: String?
    private(set) var isSubmitting = false
    private(set) var marker: RequestMarker?
    let conversationID: String
    private let transport: any AppTransport
    private let recovery: any RequestRecoveryStoring
    private var privateDisplayBlocked = false
    private let onAuthorizationFailure: () -> Void
    private let scope: String
    private let pageSize: Int

    var canSend: Bool {
        !privateDisplayBlocked && !isArchived && !isSubmitting && !unresolved && marker == nil && execution?.state != .uncertain
    }
    var shouldPoll: Bool { !privateDisplayBlocked && marker != nil && execution?.state != .uncertain }

    init(conversationID: String, transport: any AppTransport, recovery: any RequestRecoveryStoring, scope: String, pageSize: Int = 20, access: PreviewAccess? = nil, onAuthorizationFailure: @escaping () -> Void = {}) {
        self.conversationID = conversationID
        self.transport = transport
        self.recovery = recovery
        self.scope = scope
        self.pageSize = pageSize
        self.onAuthorizationFailure = onAuthorizationFailure
        access?.register(self)
    }

    func goodMorning() async { await send("Good morning") }
    func clearPrivateDisplay() {
        privateDisplayBlocked = true
        messages = []
        execution = nil
        nextCursor = nil
        errorMessage = nil
        unresolved = marker != nil
    }
    private func authorizationFailed() {
        guard !privateDisplayBlocked else { return }
        clearPrivateDisplay()
        errorMessage = "Authentication failed. Replace your local credential in Settings."
        onAuthorizationFailure()
    }

    func loadMoreMessages() async {
        guard !privateDisplayBlocked, let cursor = nextCursor else { return }
        do {
            let page = try await transport.messages(conversationID: conversationID, cursor: cursor, limit: pageSize)
            guard !privateDisplayBlocked else { return }
            merge(page.items)
            nextCursor = page.nextCursor
        } catch AppFailure.unauthorized { authorizationFailed() }
        catch { errorMessage = "Older messages are unavailable. Reconnect to refresh history." }
    }

    private func refreshMessages() async throws {
        guard !privateDisplayBlocked else { return }
        let page = try await transport.messages(conversationID: conversationID, cursor: nil, limit: pageSize)
        guard !privateDisplayBlocked else { return }
        merge(page.items)
        nextCursor = page.nextCursor
    }

    private func merge(_ incoming: [ChatMessage]) {
        var indexed = Dictionary(uniqueKeysWithValues: messages.map { ($0.id, $0) })
        for message in incoming { indexed[message.id] = message }
        messages = indexed.values.sorted { $0.sequence == $1.sequence ? $0.id < $1.id : $0.sequence < $1.sequence }
    }

    func resume() async {
        guard !privateDisplayBlocked else { return }
        do {
            marker = try recovery.load(scope: scope, conversationID: conversationID)
            try await refreshMessages()
            if marker != nil { await poll() }
        } catch AppFailure.unauthorized { authorizationFailed() }
        catch {
            guard !privateDisplayBlocked else { return }
            unresolved = true // A corrupt/unreadable marker must never be overwritten by a new send.
            errorMessage = "Preview history or recovery metadata is unavailable. Try reconnecting."
        }
    }

    func send(_ text: String) async {
        guard canSend else { return }
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, text.utf8.count <= 16_000 else {
            errorMessage = "Enter a nonblank message of at most 16,000 UTF-8 bytes."
            return
        }
        isSubmitting = true
        errorMessage = nil
        defer { isSubmitting = false }
        do {
            // Consult durable state even if this view has not finished resuming.
            if let existing = try recovery.load(scope: scope, conversationID: conversationID) {
                marker = existing
                unresolved = true
                return
            }
            let intent = RequestMarker(requestID: UUID(), conversationID: conversationID, scope: scope)
            try recovery.save(intent) // Must succeed before any dispatch.
            marker = intent
            let accepted = try await transport.submit(conversationID: conversationID, requestID: intent.requestID, content: text)
            try await apply(accepted)
        } catch AppFailure.unauthorized { authorizationFailed() }
        catch let failure as AppFailure where [.invalidInput, .archived, .busy].contains(failure) {
            do {
                try recovery.remove(scope: scope, conversationID: conversationID)
                marker = nil
                errorMessage = "The preview rejected this request before acceptance."
            } catch { markUnknown() }
        } catch {
            if marker != nil { markUnknown() }
            else { errorMessage = "Recovery metadata could not be saved. Nothing was sent." }
        }
    }

    func poll() async {
        guard !privateDisplayBlocked, !isSubmitting else { return }
        do {
            guard let intent = try marker ?? recovery.load(scope: scope, conversationID: conversationID) else { return }
            marker = intent
            guard let known = try await transport.lookup(conversationID: conversationID, requestID: intent.requestID) else {
                markUnknown()
                return
            }
            try await apply(known)
        } catch AppFailure.unauthorized { authorizationFailed() }
        catch { markUnknown() }
    }

    private func apply(_ known: Execution) async throws {
        guard !privateDisplayBlocked else { return }
        guard known.conversationID == conversationID, known.requestID == marker?.requestID else { throw AppFailure.unavailable }
        execution = known
        unresolved = false
        try await refreshMessages()
        guard !privateDisplayBlocked else { return }
        switch known.state {
        case .completed, .failed:
            try recovery.remove(scope: scope, conversationID: conversationID)
            marker = nil
            errorMessage = known.state == .failed ? "The preview turn failed. No reply was fabricated." : nil
        case .uncertain:
            unresolved = true
            errorMessage = "The outcome is uncertain. Owner review is required; do not resend."
        case .pending, .running:
            errorMessage = nil
        }
    }

    private func markUnknown() {
        guard !privateDisplayBlocked else { return }
        unresolved = true
        errorMessage = "The request outcome is unresolved. Reconnect to check; do not resend."
    }
}
