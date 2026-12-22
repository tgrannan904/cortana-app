import SwiftUI

enum LocalGreeting {
    static func text(at date: Date, calendar: Calendar = .autoupdatingCurrent) -> String {
        let hour = calendar.component(.hour, from: date)
        let period = (5..<12).contains(hour) ? "morning" : (12..<17).contains(hour) ? "afternoon" : "evening"
        return "Good \(period), Travis."
    }
}


struct ChatView: View {
    let conversation: Conversation
    @State private var state: ChatState
    @State private var draft = ""
    init(state: ChatState) {
        conversation = Conversation(id: state.conversationID)
        _state = State(initialValue: state)
    }

    var body: some View {
        VStack(spacing: 0) {
            if state.messages.isEmpty && (state.unresolved || (state.errorMessage == nil && state.execution == nil)) {
                ChatWelcomeView()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        ForEach(state.messages) { message in messageView(message) }
                        if state.isSubmitting || state.execution?.state == .pending || state.execution?.state == .running {
                            ProgressView("Thinking…").font(.caption)
                                .accessibilityIdentifier("reply-progress")
                        }
                        if let error = state.errorMessage, !state.unresolved {
                            Text(verbatim: error).font(.caption)
                                .padding(12).background(PreviewTheme.soft, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding(.horizontal, 18).padding(.vertical, 26)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            ChatComposer(draft: $draft, canSend: state.canSend, send: send,
                         goodMorning: { Task { await state.goodMorning() } })
        }
        .background(PreviewTheme.background)
    }

    private func messageView(_ message: ChatMessage) -> some View {
        HStack(alignment: .top, spacing: 0) {
            if message.role == .user { Spacer(minLength: 36) }
            VStack(alignment: .leading, spacing: 14) {
                if message.role == .assistant {
                    Label("CORTANA", systemImage: "diamond")
                        .font(.caption.weight(.semibold)).foregroundStyle(PreviewTheme.accent)
                }
                if message.role == .assistant { MarkdownView(message.content).font(.body) }
                else {
                    Text(verbatim: message.content).font(.body)
                        .textSelection(.enabled)
                }
            }
            .frame(maxWidth: message.role == .assistant ? .infinity : nil, alignment: .leading)
            .padding(16)
            .foregroundStyle(message.role == .user ? .white : PreviewTheme.ink)
            .background(message.role == .user ? PreviewTheme.user : PreviewTheme.panel,
                        in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(PreviewTheme.line, lineWidth: message.role == .assistant ? 1 : 0))
        }
    }

    private func send() {
        let text = draft
        Task {
            await state.send(text)
            if state.marker != nil || state.errorMessage == nil { draft = "" }
        }
    }
}

struct ChatWelcomeView: View {
    @ScaledMetric(relativeTo: .largeTitle) private var artworkSize = 112.0

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 28) {
                    CortanaOrb(size: min(artworkSize, 144))
                    VStack(spacing: 12) {
                        TimelineView(.periodic(from: .now, by: 60)) { context in
                            Text(LocalGreeting.text(at: context.date))
                                .font(.title2.weight(.bold)).accessibilityIdentifier("empty-greeting")
                        }
                        Text("How can I help?")
                            .font(.body).foregroundStyle(PreviewTheme.secondary)
                    }
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: max(0, geometry.size.height - 48))
                .padding(24)
            }
        }
    }
}

struct ChatComposer: View {
    @Binding var draft: String
    let canSend: Bool
    let send: () -> Void
    let goodMorning: () -> Void
    private var hasText: Bool { !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(action: goodMorning) {
                Label {
                    Text("Good Morning").fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "sun.max").font(.system(size: 20))
                }
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(PreviewTheme.soft, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!canSend).accessibilityIdentifier("good-morning")
            .accessibilityHint("Sends a synthetic Good morning request through this preview chat. No alarm or live agent is connected.")
            HStack(alignment: .bottom, spacing: 8) {
                TextField("Message Cortana", text: $draft, axis: .vertical)
                    .lineLimit(1...5)
                    .foregroundStyle(PreviewTheme.ink)
                    .accessibilityIdentifier("message-input")
                    .accessibilityLabel("Message Cortana")
                    .disabled(!canSend).submitLabel(.send).onSubmit(send)
                    .padding(.leading, 10).padding(.vertical, 8)
                Button(action: send) {
                    Image(systemName: "arrow.up").font(.system(size: 20, weight: .semibold))
                        .frame(width: 40, height: 40)
                        .background(canSend && hasText ? PreviewTheme.accent : PreviewTheme.soft, in: Circle())
                        .foregroundStyle(canSend && hasText ? PreviewTheme.onAccent : PreviewTheme.accent)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .disabled(!canSend || !hasText)
                .accessibilityLabel("Send message").accessibilityIdentifier("send-message")
            }
            .padding(8).background(PreviewTheme.panel, in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).stroke(PreviewTheme.line, lineWidth: 1))
        }
        .foregroundStyle(PreviewTheme.accent)
        .padding(.horizontal, 18).padding(.top, 10).padding(.bottom, 8)
    }
}
