import SwiftUI

struct ConversationList: View {
    let model: ShellModel
    let create: () -> Void
    let open: (String) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Conversations").font(.title.bold())
                        Text("Local samples · memory only").font(.caption).foregroundStyle(PreviewTheme.secondary)
                    }
                    Spacer(minLength: 8)
                    Button("New chat", action: create)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(PreviewTheme.onAccent)
                        .buttonStyle(.borderedProminent)
                        .disabled(model.isLoading)
                }
                HStack {
                    Text("Active").font(.subheadline.weight(.semibold))
                    Spacer()
                    Text("Archive controls arrive later").font(.caption).foregroundStyle(PreviewTheme.secondary)
                }
                .padding(12)
                .background(PreviewTheme.soft, in: RoundedRectangle(cornerRadius: 12))

                if model.conversations.isEmpty && !model.isLoading {
                    ContentUnavailableView("No conversations", systemImage: "bubble.left.and.bubble.right",
                                           description: Text("Start a new local preview conversation."))
                }
                ForEach(model.conversations) { conversation in
                    Button {
                        open(conversation.id)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "bubble.left").foregroundStyle(PreviewTheme.accent)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(verbatim: conversation.title).font(.body.weight(.semibold)).foregroundStyle(PreviewTheme.ink)
                                Text("Preview conversation").font(.caption).foregroundStyle(PreviewTheme.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(PreviewTheme.secondary)
                        }
                        .frame(minHeight: 56)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(conversation.id.hasPrefix("sample-") ? "conversation-\(conversation.id)" : "conversation-new")
                    Divider().overlay(PreviewTheme.line)
                }
            }
            .padding(20)
        }
        .background(PreviewTheme.background)
    }
}
