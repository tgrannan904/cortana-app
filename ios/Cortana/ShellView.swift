import SwiftUI

struct ShellView: View {
    private enum Screen { case chat, history, settings }
    @State private var screen: Screen = .chat
    @State private var model: ShellModel
    @State private var access: PreviewAccess
    @State private var credentials: CredentialsModel
    private let transport: any AppTransport
    private let recovery: any RequestRecoveryStoring

    init(transport: any AppTransport, recovery: any RequestRecoveryStoring = FileRecoveryStore(), credentialStore: any CredentialStoring = KeychainCredentialStore()) {
        self.transport = transport
        self.recovery = recovery
        let access = PreviewAccess()
        let model = ShellModel(transport: transport)
        access.register(model)
        _access = State(initialValue: access)
        _model = State(initialValue: model)
        _credentials = State(initialValue: CredentialsModel(store: credentialStore, onSaved: {
            access.allow()
            model.allowPrivateDisplay()
            Task { await model.load() }
        }, onRemoved: { access.block() }))
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if model.isLoading {
                ProgressView("Loading preview…").font(.caption).padding(8)
            }
            if let error = model.errorMessage {
                HStack {
                    Text(verbatim: error).font(.caption)
                    Button("Retry") { Task { await model.load(archived: model.archivedFilter) } }
                }
                .padding(12)
            }
            TabView(selection: $screen) {
                Tab("Chat", systemImage: "bubble.left.and.bubble.right", value: .chat) {
                    if access.blocked { paused }
                    else if let conversation = model.selectedConversation {
                        ChatView(conversation: conversation, transport: transport, recovery: recovery, access: access) {
                            Task { await model.setArchived(id: conversation.id, archived: false) }
                        }.id("\(conversation.id)-\(access.generation)")
                    } else {
                        ContentUnavailableView("No conversation selected", systemImage: "bubble.left")
                    }
                }
                Tab("History", systemImage: "text.bubble", value: .history) {
                    if access.blocked { paused }
                    else {
                        ConversationList(model: model, create: createConversation) { id in
                            model.openConversation(id: id)
                            screen = .chat
                        }
                    }
                }
                Tab("Settings", systemImage: "gearshape", value: .settings) {
                    SettingsView(model: credentials)
                }
            }
            .toolbarBackground(PreviewTheme.panel, for: .tabBar)
        }
        .foregroundStyle(PreviewTheme.ink)
        .background(PreviewTheme.background)
        .tint(PreviewTheme.accent)
        .task { await model.load() }
        .background(PrivacyShield().allowsHitTesting(false))
    }

    private var paused: some View {
        ContentUnavailableView("Access paused", systemImage: "lock", description: Text("Replace your local credential in Settings to continue. Conversation history has not been deleted."))
    }

    private var header: some View {
        HStack(spacing: 12) {
            CortanaOrb()
            VStack(alignment: .leading, spacing: 4) {
                Text("Cortana").font(.title3.weight(.semibold))
                Text("Local preview · no server connection")
                    .font(.caption2).foregroundStyle(PreviewTheme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            Button(action: createConversation) {
                Image(systemName: "square.and.pencil").font(.body.weight(.medium))
                    .foregroundStyle(PreviewTheme.accent)
                    .frame(width: 44, height: 44)
                    .background(PreviewTheme.soft, in: RoundedRectangle(cornerRadius: 13))
            }
            .disabled(model.isLoading || access.blocked)
            .accessibilityLabel("New conversation")
            .accessibilityIdentifier("new-conversation")
        }
        .padding(.horizontal, 20).padding(.vertical, 12)
        .background(PreviewTheme.background)
        .overlay(alignment: .bottom) { Rectangle().fill(PreviewTheme.line).frame(height: 1) }
    }

    private func createConversation() {
        Task {
            await model.createConversation()
            if model.errorMessage == nil { screen = .chat }
        }
    }
}
