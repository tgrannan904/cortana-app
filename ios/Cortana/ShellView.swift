import SwiftUI

struct ShellView: View {
    @State private var model: ShellModel
    @State private var access: PreviewAccess
    @State private var credentials: CredentialsModel
    @State private var showsSettings = false
    @State private var emptyDraft = ""
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase

    init(transport: any AppTransport, recovery: any RequestRecoveryStoring = FileRecoveryStore(),
         credentialStore: any CredentialStoring = KeychainCredentialStore(),
         initialConversation: Conversation? = nil, initialMessages: [ChatMessage] = [],
         activeStore: any ActiveConversationStoring = FileActiveConversationStore()) {
        let access = PreviewAccess()
        let model = ShellModel(transport: transport, activeStore: activeStore, recovery: recovery, access: access,
                               initialMessages: initialMessages, initialConversation: initialConversation)
        access.register(model)
        _access = State(initialValue: access)
        _model = State(initialValue: model)
        _credentials = State(initialValue: CredentialsModel(store: credentialStore, onSaved: {
            access.allow()
            model.allowPrivateDisplay()
        }, onRemoved: { access.block() }))
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if model.isLoading {
                ProgressView("Preparing preview chat…").font(.caption).padding(8)
            }
            if let error = model.errorMessage {
                Text(verbatim: error)
                    .font(.caption).foregroundStyle(PreviewTheme.secondary).padding(12)
            }
            if access.blocked {
                ContentUnavailableView("Access paused", systemImage: "lock",
                    description: Text("Replace your local credential in Settings to continue."))
            } else if let chat = model.chat {
                if model.isContinuing && !chat.hasSubmittedMessage {
                    Label("Continuing your conversation", systemImage: "arrow.turn.down.right")
                        .font(.caption).foregroundStyle(PreviewTheme.secondary).padding(.horizontal, 18).padding(.top, 6)
                        .accessibilityIdentifier("continuing-conversation")
                }
                if model.sessionUnavailable {
                    Text("Conversation unavailable. Nothing was replaced. Use New Chat to start fresh.")
                        .font(.caption).foregroundStyle(PreviewTheme.secondary).padding(12)
                        .accessibilityIdentifier("conversation-unavailable")
                }
                ChatView(state: chat).id("\(chat.conversationID)-\(access.generation)")
            } else {
                ChatWelcomeView()
                ChatComposer(draft: $emptyDraft, canSend: false, send: {}, goodMorning: {})
            }
        }
        .foregroundStyle(PreviewTheme.ink)
        .background(PreviewTheme.background)
        .tint(PreviewTheme.accent)
        .sheet(isPresented: $showsSettings) {
            SettingsView(model: credentials)
                .presentationDragIndicator(.visible)
                .presentationDetents([.fraction(0.82), .large])
        }
        .task { await model.resume() }
        .task(id: PollKey(ids: model.outstandingIDs, creation: model.pendingCreationID, active: scenePhase == .active, generation: access.generation)) {
            guard scenePhase == .active, !access.blocked else { return }
            var attempts = 0
            while (!model.outstandingIDs.isEmpty || model.hasCreationToCheck) && !Task.isCancelled && attempts < 120 {
                do { try await Task.sleep(for: .seconds(attempts < 15 ? 2 : 10)) } catch { return }
                guard !Task.isCancelled, !access.blocked else { return }
                if model.hasCreationToCheck { await model.resume() }
                else { await model.pollOutstanding() }
                attempts += 1
            }
        }
        .onChange(of: scenePhase) { _, phase in if phase == .active { Task { await model.resume() } } }
        .onChange(of: access.generation) { _, _ in
            emptyDraft = ""
            if !access.blocked { Task { await model.resume() } }
        }
        .alert("Request not confirmed", isPresented: Binding(get: { !model.notices.isEmpty && !access.blocked && !showsSettings && model.confirmationMessage == nil }, set: { _ in })) {
            Button("OK") {
                for notice in model.notices { model.dismissNotice(notice.id) }
            }
        } message: {
            Text("I couldn't confirm your request. If you asked me to make a change, please verify it before trying again.")
        }
        .alert("Start a new chat?", isPresented: Binding(get: { model.confirmationMessage != nil }, set: { if !$0 { model.cancelNewChat() } })) {
            Button("Cancel", role: .cancel) { model.cancelNewChat() }
            Button("Start New Chat") { Task { await model.createConversation(confirmed: true) } }
        } message: { Text(model.confirmationMessage ?? "") }
        .background(PrivacyShield().allowsHitTesting(false))
    }

    private struct PollKey: Equatable { let ids: [UUID]; let creation: UUID?; let active: Bool; let generation: Int }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            if dynamicTypeSize.isAccessibilitySize {
                headerIdentity
                HStack { Spacer(); headerActions }
            } else {
                HStack(spacing: 12) {
                    headerIdentity
                    Spacer(minLength: 4)
                    headerActions
                }
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 18).padding(.vertical, 12)
        .background(PreviewTheme.background)
        .overlay(alignment: .bottom) { Rectangle().fill(PreviewTheme.line).frame(height: 1) }
    }

    private var headerIdentity: some View {
        HStack(spacing: 12) {
            CortanaOrb()
            VStack(alignment: .leading, spacing: 3) {
                Text("Cortana").font(.title3.weight(.bold))
                Text("Local preview")
                    .font(.caption).foregroundStyle(PreviewTheme.secondary)
                    .accessibilityHint("No server connection. All replies in this preview are synthetic.")
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var headerActions: some View {
        HStack(spacing: 12) {
            Button(action: createConversation) {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 20)).foregroundStyle(PreviewTheme.accent).frame(width: 44, height: 44)
            }
            .disabled(!model.canCreateConversation || access.blocked)
            .accessibilityLabel("New Chat")
            .accessibilityHint("Starts a fresh isolated chat. Outstanding work or unavailable context requires confirmation.")
            .accessibilityIdentifier("new-conversation")
            Button { showsSettings = true } label: {
                Image(systemName: "gearshape").font(.system(size: 20))
                    .foregroundStyle(PreviewTheme.accent).frame(width: 44, height: 44)
            }
            .accessibilityLabel("Settings")
            .accessibilityIdentifier("settings-button")
        }
    }

    private func createConversation() {
        guard !access.blocked else { return }
        Task { await model.createConversation() }
    }
}
