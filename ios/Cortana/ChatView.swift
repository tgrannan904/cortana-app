import SwiftUI

struct ChatView: View {
    let conversation: Conversation
    let restore: () -> Void
    @State private var state: ChatState
    @State private var draft = ""
    @Environment(\.scenePhase) private var scenePhase

    init(conversation: Conversation, transport: any AppTransport, recovery: any RequestRecoveryStoring, access: PreviewAccess? = nil, restore: @escaping () -> Void = {}) {
        self.conversation = conversation
        self.restore = restore
        let state = ChatState(conversationID: conversation.id, transport: transport, recovery: recovery, scope: "local-preview-owner-v1", access: access, onAuthorizationFailure: { access?.block() })
        state.isArchived = conversation.archived
        _state = State(initialValue: state)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(verbatim: conversation.title).font(.caption.weight(.semibold))
                        .foregroundStyle(PreviewTheme.secondary).frame(maxWidth: .infinity)
                    if conversation.archived {
                        Text("Archived conversation").font(.headline)
                        Button("Restore conversation", action: restore)
                    }
                    if state.nextCursor != nil {
                        Button("Load older messages") { Task { await state.loadMoreMessages() } }
                    }
                    if state.messages.isEmpty {
                        ContentUnavailableView("How can I help you today?", systemImage: "sparkle",
                                               description: Text("Start a synthetic preview conversation. No production agent is connected."))
                    }
                    ForEach(state.messages) { message in
                        messageView(message)
                    }
                    if let execution = state.execution {
                        Text(execution.state.rawValue.capitalized).font(.caption.weight(.semibold))
                            .foregroundStyle(PreviewTheme.accent).accessibilityIdentifier("execution-status")
                    }
                    if let error = state.errorMessage {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(verbatim: error).font(.caption)
                            Button("Check status") { Task { await state.poll() } }
                        }
                        .padding(12).background(PreviewTheme.soft, in: RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding(20)
            }
            composer
        }
        .background(PreviewTheme.background)
        .task { await state.resume() }
        .task(id: PollKey(requestID: state.marker?.requestID, active: scenePhase == .active)) {
            guard scenePhase == .active else { return }
            var attempts = 0
            while state.shouldPoll && !Task.isCancelled && attempts < 120 {
                do { try await Task.sleep(for: .seconds(attempts < 15 ? 2 : 10)) }
                catch { return }
                guard !Task.isCancelled else { return }
                await state.poll()
                attempts += 1
            }
        }
        .onChange(of: conversation.archived) { _, archived in state.isArchived = archived }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await state.resume() } }
        }
    }

    private struct PollKey: Equatable { let requestID: UUID?; let active: Bool }

    private func messageView(_ message: ChatMessage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if message.role == .assistant {
                Label("CORTANA · PREVIEW", systemImage: "sparkle")
                    .font(.caption2.weight(.semibold)).foregroundStyle(PreviewTheme.accent)
            }
            if message.role == .assistant { MarkdownView(message.content).font(.body) }
            else { Text(verbatim: message.content).font(.body).textSelection(.enabled) }
        }
        .padding(16)
        .foregroundStyle(message.role == .user ? .white : PreviewTheme.ink)
        .background(message.role == .user ? PreviewTheme.user : PreviewTheme.panel, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(PreviewTheme.line, lineWidth: message.role == .assistant ? 1 : 0))
        .frame(maxWidth: .infinity, alignment: message.role == .user ? .trailing : .leading)
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button { Task { await state.goodMorning() } } label: {
                Label("Good Morning · preview", systemImage: "sun.max").font(.caption).padding(10)
                    .background(PreviewTheme.soft, in: Capsule())
            }
            .disabled(!state.canSend).accessibilityIdentifier("good-morning")
            .accessibilityHint("Sends a synthetic Good morning message through this chat. No alarm or live writes.")
            HStack {
                TextField("Message Cortana", text: $draft)
                    .accessibilityIdentifier("message-input")
                    .disabled(!state.canSend).submitLabel(.send).onSubmit(send)
                    .padding(.leading, 12)
                Button(action: send) {
                    Image(systemName: "arrow.up").font(.body.weight(.semibold))
                        .frame(width: 44, height: 44).background(PreviewTheme.soft, in: RoundedRectangle(cornerRadius: 14))
                }
                .disabled(!state.canSend || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityLabel("Send message").accessibilityIdentifier("send-message")
            }
            .padding(6).background(PreviewTheme.panel, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(PreviewTheme.line, lineWidth: 1))
            Text("Local preview · synthetic replies · memory-only server")
                .font(.caption2).foregroundStyle(PreviewTheme.secondary).frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 16).padding(.bottom, 8)
    }

    private func send() {
        let text = draft
        Task {
            await state.send(text)
            if state.marker != nil || state.errorMessage == nil { draft = "" }
        }
    }
}
