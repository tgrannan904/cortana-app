import Foundation
import Observation

@MainActor @Observable
final class ChatState: PrivateDisplayClearing {
    private(set) var hasSubmittedMessage = false
    var sessionAvailable = true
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
    private var displaysMessages = true
    private let onOutcome: (Execution) -> Void
    private let scope: String

    var canSend: Bool {
        !privateDisplayBlocked && sessionAvailable && !isSubmitting && !unresolved && marker == nil && execution?.state != .uncertain
    }

    init(conversationID: String, transport: any AppTransport, recovery: any RequestRecoveryStoring, scope: String, initialMessages: [ChatMessage] = [], initialMarker: RequestMarker? = nil, access: PreviewAccess? = nil, onAuthorizationFailure: @escaping () -> Void = {}, onOutcome: @escaping (Execution) -> Void = { _ in }) {
        self.conversationID = conversationID
        self.transport = transport
        self.recovery = recovery
        self.scope = scope
        marker = initialMarker.flatMap { $0.conversationID == conversationID && $0.scope == scope ? $0 : nil }
        messages = initialMessages.filter { $0.conversationID == conversationID }
        self.onAuthorizationFailure = onAuthorizationFailure
        self.onOutcome = onOutcome
        access?.register(self)
    }

    func retireDisplay() {
        displaysMessages = false
        messages = []; errorMessage = nil
        if var status = execution { status.response = .unavailable; execution = status }
    }
    func goodMorning() async { await send("Good morning") }
    func acknowledgeWarning() throws {
        guard !privateDisplayBlocked, let marker,
              var saved = try recovery.load(scope: scope, conversationID: conversationID),
              saved.requestID == marker.requestID else { throw AppFailure.conflict }
        saved.warningAcknowledged = true
        try recovery.save(saved)
        self.marker = saved
    }
    func clearPrivateDisplay() {
        privateDisplayBlocked = true
        messages = []
        execution = nil
        errorMessage = nil
        unresolved = marker != nil
    }
    private func authorizationFailed() {
        guard !privateDisplayBlocked else { return }
        clearPrivateDisplay()
        errorMessage = "Authentication failed. Replace your local credential in Settings."
        onAuthorizationFailure()
    }

    func resume() async {
        guard !privateDisplayBlocked, !isSubmitting else { return }
        do {
            marker = try recovery.load(scope: scope, conversationID: conversationID)
            if marker != nil { await poll() }
        } catch { markUnknown() }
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
            if displaysMessages { messages.append(ChatMessage(id: intent.requestID.uuidString + ":user", conversationID: conversationID,
                                        role: .user, content: text)) }
            hasSubmittedMessage = true
            let accepted = try await transport.submit(conversationID: conversationID, requestID: intent.requestID, content: text)
            try apply(accepted)
        } catch AppFailure.unauthorized { authorizationFailed() }
        catch let failure as AppFailure where [.invalidInput, .busy].contains(failure) {
            guard !privateDisplayBlocked else { return }
            do {
                if let id = marker?.requestID { messages.removeAll { $0.id == id.uuidString + ":user" } }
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
        var observedIntent: RequestMarker?
        do {
            guard let intent = try marker ?? recovery.load(scope: scope, conversationID: conversationID) else { return }
            marker = intent
            observedIntent = intent
            let known = try await transport.lookup(conversationID: conversationID, requestID: intent.requestID)
            guard !privateDisplayBlocked, marker?.requestID == intent.requestID else { return }
            guard let known else {
                markUnknown()
                return
            }
            try apply(known)
        } catch AppFailure.unauthorized { authorizationFailed() }
        catch {
            guard marker?.requestID == observedIntent?.requestID else { return }
            markUnknown()
        }
    }

    private func apply(_ known: Execution) throws {
        guard !privateDisplayBlocked else { return }
        guard known.conversationID == conversationID, known.requestID == marker?.requestID else { throw AppFailure.unavailable }
        var displayed = known
        if !displaysMessages { displayed.response = .unavailable }
        execution = displayed
        unresolved = false
        switch known.state {
        case .completed, .failed:
            var cleanupFailed = false
            do {
                try recovery.remove(scope: scope, conversationID: conversationID)
                marker = nil
            } catch { cleanupFailed = true }
            if known.state == .failed {
                errorMessage = "The preview turn failed. No reply was fabricated."
            } else if displaysMessages, case let .complete(parts) = known.response,
                      parts.contains(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                for (index, text) in parts.enumerated() {
                    let id = known.requestID.uuidString + ":assistant:\(index)"
                    if !messages.contains(where: { $0.id == id }) {
                        messages.append(ChatMessage(id: id, conversationID: conversationID, role: .assistant, content: text))
                    }
                }
                errorMessage = nil
            } else {
                errorMessage = "Request finished. The original response is unavailable."
            }
            if cleanupFailed { errorMessage = "Please wait before sending another message." }
        case .uncertain:
            unresolved = true
            errorMessage = "I couldn't confirm your request. If you asked me to make a change, please verify it before trying again."
        case .pending, .running:
            errorMessage = nil
        }
        if [.completed, .failed, .uncertain].contains(known.state) { onOutcome(known) }
    }

    private func markUnknown() {
        guard !privateDisplayBlocked else { return }
        if let execution, [.completed, .failed].contains(execution.state) {
            errorMessage = "Please wait before sending another message."
            return
        }
        unresolved = true
        errorMessage = "I couldn't confirm your request. If you asked me to make a change, please verify it before trying again."
        if let marker { onOutcome(Execution(requestID: marker.requestID, conversationID: conversationID, state: .uncertain)) }
    }
}
