import Foundation
import Observation

@MainActor @Observable
final class ShellModel: PrivateDisplayClearing {
    private(set) var notices: [OperationNotice] = []
    private(set) var selectedConversation: Conversation?
    private(set) var chat: ChatState?
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    private(set) var isContinuing = false
    private(set) var sessionUnavailable = false
    private(set) var confirmationMessage: String?
    private var states: [String: ChatState] = [:]
    private var isPolling = false
    private var leavingRequests: Set<UUID> = []
    private var displayEpoch = 0
    private var displayBlocked = false
    private var storageBlocked = false
    private var didResume = false
    private var record: ActiveConversationRecord
    private let transport: any AppTransport
    private let activeStore: (any ActiveConversationStoring)?
    private let recovery: any RequestRecoveryStoring
    private let scope: String
    private let access: PreviewAccess?

    var canCreateConversation: Bool {
        !displayBlocked && !isLoading && !storageBlocked && (didResume || activeStore == nil) && record.creation == nil
    }
    var outstandingIDs: [UUID] { states.values.compactMap { $0.marker?.requestID }.sorted { $0.uuidString < $1.uuidString } }
    var hasCreationToCheck: Bool { record.creation != nil }
    var pendingCreationID: UUID? { record.creation?.requestID }

    init(transport: any AppTransport, activeStore: (any ActiveConversationStoring)? = nil,
         recovery: any RequestRecoveryStoring = FileRecoveryStore(), scope: String = "local-preview-owner-v1",
         access: PreviewAccess? = nil, initialMessages: [ChatMessage] = [], initialConversation: Conversation? = nil) {
        self.transport = transport; self.activeStore = activeStore; self.recovery = recovery; self.scope = scope; self.access = access
        record = ActiveConversationRecord(scope: scope, conversationID: initialConversation?.id, creation: nil)
        if let initialConversation { activate(initialConversation.id, messages: initialMessages) }
    }

    func resume() async {
        guard !displayBlocked, !isLoading else { return }
        let epoch = displayEpoch
        isLoading = true
        defer { if epoch == displayEpoch { isLoading = false } }
        do {
            if let saved = try activeStore?.load(scope: scope) { record = saved }
            guard accepts(epoch) else { return }
            storageBlocked = false; didResume = true; errorMessage = nil
            let savedMarkers = try recovery.markers(scope: scope)
            if let id = record.conversationID, selectedConversation?.id != id {
                activate(id, marker: savedMarkers.first { $0.conversationID == id }); isContinuing = true
            }
            for marker in savedMarkers where states[marker.conversationID] == nil {
                let state = makeState(marker.conversationID, marker: marker)
                state.retireDisplay(); states[marker.conversationID] = state
            }
            if let creation = record.creation {
                if let known = try await transport.lookupCreation(requestID: creation.requestID) {
                    try applyCreation(known, intent: creation, epoch: epoch)
                } else { creationUnknown() }
            }
            await validate(epoch)
            await pollOutstanding()
        } catch AppFailure.unauthorized { access?.block(); clearPrivateDisplay() }
        catch {
            guard accepts(epoch) else { return }
            storageBlocked = true; chat?.sessionAvailable = false
            errorMessage = "Conversation or recovery information is unavailable. Please try opening the app again."
        }
    }

    func createConversation(confirmed: Bool = false) async {
        if !didResume && activeStore != nil { await resume() }
        guard canCreateConversation else { return }
        if (sessionUnavailable || !outstandingIDs.isEmpty || chat?.isSubmitting == true) && !confirmed {
            confirmationMessage = "Start a fresh isolated chat? Existing context will stay in the previous session. Any outstanding request may still complete; it will not be canceled or sent again."
            return
        }
        confirmationMessage = nil
        let epoch = displayEpoch
        isLoading = true
        defer { if epoch == displayEpoch { isLoading = false } }
        do {
            leavingRequests = Set(outstandingIDs)
            let intent = CreationIntent(requestID: UUID(), previousConversationID: selectedConversation?.id, acknowledgeOutstanding: confirmed)
            var pending = record; pending.creation = intent
            try persist(pending) // Must succeed before a New Chat attempt.
            chat?.sessionAvailable = false
            let result = try await transport.createConversation(requestID: intent.requestID, previousConversationID: intent.previousConversationID,
                                                               acknowledgeOutstanding: intent.acknowledgeOutstanding)
            try applyCreation(result, intent: intent, epoch: epoch)
            await validate(epoch)
        } catch AppFailure.unauthorized { access?.block(); clearPrivateDisplay() }
        catch let failure as AppFailure where [.invalidInput, .busy].contains(failure) {
            guard accepts(epoch) else { return }
            do { var rejected = record; rejected.creation = nil; try persist(rejected) } catch { storageBlocked = true }
            errorMessage = "New Chat was rejected before acceptance. The current conversation was kept."
            await validate(epoch)
        } catch {
            guard accepts(epoch) else { return }
            if record.creation != nil { creationUnknown() }
            else { storageBlocked = true; errorMessage = "Recovery metadata could not be saved. No new chat was started." }
        }
    }
    func pollOutstanding() async {
        guard !displayBlocked, !isPolling else { return }
        isPolling = true
        defer { isPolling = false }
        // Snapshot references: a new chat may become active while these read-only lookups wait.
        for state in Array(states.values) {
            guard !displayBlocked else { return }
            if state.marker != nil { await state.poll() }
            else { await state.resume() }
        }
    }
    func dismissNotice(_ id: UUID) {
        guard !displayBlocked else { return }
        do {
            if var creation = record.creation, creation.requestID == id {
                creation.warningAcknowledged = true
                var updated = record; updated.creation = creation
                try persist(updated)
            } else if let state = states.values.first(where: { $0.marker?.requestID == id }) {
                try state.acknowledgeWarning()
            }
            notices.removeAll { $0.id == id }
        } catch {
            errorMessage = "Your acknowledgement could not be saved. Please try again."
        }
    }
    func cancelNewChat() { confirmationMessage = nil }

    private func persist(_ updated: ActiveConversationRecord) throws {
        try activeStore?.save(updated); record = updated
    }
    private func applyCreation(_ result: ConversationCreation, intent: CreationIntent, epoch: Int) throws {
        guard accepts(epoch) else { return }
        // Acknowledging presentation while lookup waits must not change creation identity.
        guard let current = record.creation, current.requestID == intent.requestID,
              current.previousConversationID == intent.previousConversationID,
              current.acknowledgeOutstanding == intent.acknowledgeOutstanding,
              result.requestID == intent.requestID else { throw AppFailure.conflict }
        switch result.state {
        case .completed:
            guard let id = result.conversationID, !id.isEmpty, id.utf8.count <= 128, id != intent.previousConversationID else { throw AppFailure.conflict }
            try persist(ActiveConversationRecord(scope: scope, conversationID: id, creation: nil))
            notices.removeAll { $0.id == intent.requestID }
            let previous = chat
            let previousResult = previous?.execution
            previous?.retireDisplay()
            activate(id); isContinuing = false; errorMessage = nil; sessionUnavailable = false
            if let result = previousResult, leavingRequests.contains(result.requestID) { receiveOutcome(result) }
            states = states.filter { $0.value === chat || $0.value.marker != nil }
            leavingRequests = []
        case .failed:
            var rejected = record; rejected.creation = nil; try persist(rejected)
            notices.removeAll { $0.id == intent.requestID }
            errorMessage = "New Chat did not start. The existing conversation was kept."
        case .pending, .running:
            errorMessage = "Starting a new chat…"
        case .uncertain: creationUnknown()
        }
    }
    private func creationUnknown() {
        chat?.sessionAvailable = false
        errorMessage = nil
        if let creation = record.creation, creation.warningAcknowledged != true,
           !notices.contains(where: { $0.id == creation.requestID }) {
            notices.append(OperationNotice(id: creation.requestID, kind: .uncertain))
        }
    }
    private func makeState(_ id: String, messages: [ChatMessage] = [], marker: RequestMarker? = nil) -> ChatState {
        ChatState(conversationID: id, transport: transport, recovery: recovery, scope: scope, initialMessages: messages, initialMarker: marker,
                  access: access, onAuthorizationFailure: { [weak self] in self?.access?.block(); self?.clearPrivateDisplay() },
                  onOutcome: { [weak self] in self?.receiveOutcome($0) })
    }
    private func activate(_ id: String, messages: [ChatMessage] = [], marker: RequestMarker? = nil) {
        selectedConversation = Conversation(id: id)
        let state = makeState(id, messages: messages, marker: marker)
        states[id] = state; chat = state
    }
    private func receiveOutcome(_ result: Execution) {
        guard !displayBlocked else { return }
        switch result.state {
        case .completed, .failed:
            notices.removeAll { $0.id == result.requestID }
            if result.conversationID != selectedConversation?.id, states[result.conversationID]?.marker == nil {
                states.removeValue(forKey: result.conversationID)
            }
            return
        case .uncertain: break
        case .pending, .running: return
        }
        if states[result.conversationID]?.marker?.warningAcknowledged != true,
           !notices.contains(where: { $0.id == result.requestID }) {
            notices.append(OperationNotice(id: result.requestID, kind: .uncertain))
        }
    }
    private func validate(_ epoch: Int) async {
        guard accepts(epoch), let chat, record.creation == nil else { return }
        chat.sessionAvailable = false
        do {
            let available = try await transport.validate(conversationID: chat.conversationID)
            guard accepts(epoch), self.chat === chat else { return }
            sessionUnavailable = !available; chat.sessionAvailable = available
        } catch AppFailure.unauthorized { access?.block(); clearPrivateDisplay() }
        catch {
            guard accepts(epoch), self.chat === chat else { return }
            sessionUnavailable = true; chat.sessionAvailable = false
            errorMessage = "Could not verify this conversation. Check your connection before continuing."
        }
    }
    func clearPrivateDisplay() {
        displayBlocked = true; displayEpoch &+= 1
        for state in states.values { state.clearPrivateDisplay() }
        states = [:]; notices = []; leavingRequests = []
        chat = nil; selectedConversation = nil
        confirmationMessage = nil; errorMessage = nil; isLoading = false; isContinuing = false; didResume = false
    }
    func allowPrivateDisplay() { displayBlocked = false; displayEpoch &+= 1 }
    private func accepts(_ epoch: Int) -> Bool { !displayBlocked && epoch == displayEpoch }
}
