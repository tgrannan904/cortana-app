import Observation

@MainActor @Observable
final class ShellModel: PrivateDisplayClearing {
    private(set) var nextCursor: String?
    private(set) var archivedFilter = false
    private(set) var conversations: [Conversation] = []
    private(set) var selectedConversation: Conversation?
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    private var displayEpoch = 0
    private var displayBlocked = false
    private let pageSize: Int
    private let transport: any AppTransport

    init(transport: any AppTransport, pageSize: Int = 20) {
        self.transport = transport
        self.pageSize = pageSize
    }

    func load(archived: Bool = false) async {
        guard !displayBlocked else { return }
        let epoch = displayEpoch
        isLoading = true
        errorMessage = nil
        defer { if epoch == displayEpoch { isLoading = false } }
        do {
            let page = try await transport.conversationPage(archived: archived, cursor: nil, limit: pageSize)
            guard accepts(epoch) else { return }
            conversations = page.items
            nextCursor = page.nextCursor
            archivedFilter = archived
            if selectedConversation == nil { selectedConversation = conversations.first }
        } catch {
            errorMessage = "Could not load preview conversations. Try again."
        }
    }

    func createConversation() async {
        guard !displayBlocked else { return }
        let epoch = displayEpoch
        isLoading = true
        errorMessage = nil
        defer { if epoch == displayEpoch { isLoading = false } }
        do {
            let conversation = try await transport.createConversation()
            guard accepts(epoch) else { return }
            if archivedFilter { conversations = []; nextCursor = nil }
            archivedFilter = false
            conversations.insert(conversation, at: 0)
            selectedConversation = conversation
        } catch {
            errorMessage = "Could not create a preview conversation. Try again."
        }
    }

    func clearPrivateDisplay() {
        displayBlocked = true
        displayEpoch &+= 1
        conversations = []
        selectedConversation = nil
        nextCursor = nil
        errorMessage = nil
        isLoading = false
    }
    func allowPrivateDisplay() { displayBlocked = false; displayEpoch &+= 1 }
    private func accepts(_ epoch: Int) -> Bool { !displayBlocked && epoch == displayEpoch }

    func loadMore() async {
        guard !displayBlocked, let cursor = nextCursor, !isLoading else { return }
        let epoch = displayEpoch
        isLoading = true
        defer { if epoch == displayEpoch { isLoading = false } }
        do {
            let page = try await transport.conversationPage(archived: archivedFilter, cursor: cursor, limit: pageSize)
            guard accepts(epoch) else { return }
            conversations.append(contentsOf: page.items.filter { item in !conversations.contains { $0.id == item.id } })
            nextCursor = page.nextCursor
        } catch { errorMessage = "This list page is unavailable. Refresh the list." }
    }

    func rename(id: String, title: String) async {
        guard !displayBlocked else { return }
        let epoch = displayEpoch
        do {
            let updated = try await transport.updateConversation(id: id, title: title, archived: nil)
            guard accepts(epoch) else { return }
            replace(updated)
            errorMessage = nil
        } catch { errorMessage = "Use a nonblank title of at most 80 characters without control characters." }
    }

    func setArchived(id: String, archived: Bool) async {
        guard !displayBlocked else { return }
        let epoch = displayEpoch
        do {
            let updated = try await transport.updateConversation(id: id, title: nil, archived: archived)
            guard accepts(epoch) else { return }
            replace(updated)
            await load(archived: archivedFilter)
        } catch { errorMessage = "Could not update this conversation. Try again." }
    }

    private func replace(_ updated: Conversation) {
        if let index = conversations.firstIndex(where: { $0.id == updated.id }) { conversations[index] = updated }
        if selectedConversation?.id == updated.id { selectedConversation = updated }
    }

    func openConversation(id: String) {
        guard !displayBlocked else { return }
        guard let conversation = conversations.first(where: { $0.id == id }) else {
            errorMessage = "This preview conversation is unavailable."
            return
        }
        selectedConversation = conversation
        errorMessage = nil
    }
}
