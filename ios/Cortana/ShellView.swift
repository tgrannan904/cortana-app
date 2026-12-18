import SwiftUI

struct ShellView: View {
    private enum Screen { case chat, history, settings }
    @State private var screen: Screen = .chat
    @State private var model: ShellModel
    private let transport: any AppTransport
    private let recovery = FileRecoveryStore()

    init(transport: any AppTransport) {
        self.transport = transport
        _model = State(initialValue: ShellModel(transport: transport))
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
                    Button("Retry") { Task { await model.load() } }
                }
                .padding(12)
            }
            TabView(selection: $screen) {
                Tab("Chat", systemImage: "bubble.left.and.bubble.right", value: .chat) {
                    if let conversation = model.selectedConversation {
                        ChatView(conversation: conversation, transport: transport, recovery: recovery) {
                            Task { await model.setArchived(id: conversation.id, archived: false) }
                        }.id(conversation.id)
                    } else {
                        ContentUnavailableView("No conversation selected", systemImage: "bubble.left")
                    }
                }
                Tab("History", systemImage: "text.bubble", value: .history) {
                    ConversationList(model: model, create: createConversation) { id in
                        model.openConversation(id: id)
                        screen = .chat
                    }
                }
                Tab("Settings", systemImage: "gearshape", value: .settings) {
                    PreviewSettings()
                }
            }
            .toolbarBackground(PreviewTheme.panel, for: .tabBar)
        }
        .foregroundStyle(PreviewTheme.ink)
        .background(PreviewTheme.background)
        .tint(PreviewTheme.accent)
        .task { await model.load() }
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
            .disabled(model.isLoading)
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
