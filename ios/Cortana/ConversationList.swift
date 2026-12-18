import SwiftUI

struct ConversationList: View {
    let model: ShellModel
    let create: () -> Void
    let open: (String) -> Void
    @State private var renameID: String?
    @State private var renameTitle = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(model.archivedFilter ? "Archived Conversations" : "Conversations").font(.title.bold())
                        Text("Local samples · memory only").font(.caption).foregroundStyle(PreviewTheme.secondary)
                    }
                    Spacer(minLength: 8)
                    Button("New chat", action: create)
                        .font(.subheadline.weight(.semibold)).foregroundStyle(PreviewTheme.onAccent)
                        .buttonStyle(.borderedProminent).disabled(model.isLoading)
                }
                Picker("Conversations", selection: Binding(get: { model.archivedFilter }, set: { archived in
                    Task { await model.load(archived: archived) }
                })) {
                    Text("Active").tag(false)
                    Text("Archived").tag(true)
                }
                .pickerStyle(.segmented).disabled(model.isLoading)

                if model.conversations.isEmpty && !model.isLoading {
                    ContentUnavailableView("No conversations here", systemImage: "bubble.left.and.bubble.right",
                                           description: Text(model.archivedFilter ? "Archived conversations retain their history." : "Start a new local preview conversation."))
                }
                ForEach(model.conversations) { conversation in
                    HStack(spacing: 12) {
                        Button { open(conversation.id) } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "bubble.left").foregroundStyle(PreviewTheme.accent)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(verbatim: conversation.title).font(.body.weight(.semibold)).foregroundStyle(PreviewTheme.ink)
                                    Text("Preview conversation").font(.caption).foregroundStyle(PreviewTheme.secondary)
                                }
                                Spacer()
                            }
                            .frame(minHeight: 56).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier(conversation.id.hasPrefix("sample-") ? "conversation-\(conversation.id)" : "conversation-new")
                        Menu {
                            Button("Rename", systemImage: "pencil") { renameID = conversation.id; renameTitle = conversation.title }
                            Button(conversation.archived ? "Restore" : "Archive", systemImage: conversation.archived ? "arrow.uturn.backward" : "archivebox") {
                                Task { await model.setArchived(id: conversation.id, archived: !conversation.archived) }
                            }
                        } label: {
                            Image(systemName: "ellipsis").frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Conversation actions: \(conversation.title)")
                        .accessibilityIdentifier("actions-\(conversation.id)")
                    }
                    Divider().overlay(PreviewTheme.line)
                }
                if model.nextCursor != nil {
                    Button("Load more conversations") { Task { await model.loadMore() } }.disabled(model.isLoading)
                }
            }
            .padding(20)
        }
        .background(PreviewTheme.background)
        .task { await model.load(archived: model.archivedFilter) }
        .alert("Rename conversation", isPresented: Binding(get: { renameID != nil }, set: { if !$0 { renameID = nil } })) {
            TextField("Conversation title", text: $renameTitle)
            Button("Save") {
                guard let id = renameID else { return }
                let title = renameTitle
                Task { await model.rename(id: id, title: title) }
                renameID = nil
            }
            Button("Cancel", role: .cancel) { renameID = nil }
        } message: { Text("Use a nonblank title of at most 80 characters.") }
    }
}
