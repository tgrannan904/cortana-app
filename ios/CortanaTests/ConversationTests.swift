import XCTest
@testable import Cortana

@MainActor
final class ConversationTests: XCTestCase {
    private func server() -> MockAppTransport {
        MockAppTransport(seed: [Conversation(id: "one", title: "One"), Conversation(id: "two", title: "Two"), Conversation(id: "three", title: "Three")])
    }
    private func complete(_ server: MockAppTransport, text: String = "Original") async throws {
        let id = UUID()
        _ = try await server.submit(conversationID: "one", requestID: id, content: text)
        _ = try await server.lookup(conversationID: "one", requestID: id)
        _ = try await server.lookup(conversationID: "one", requestID: id)
    }

    func testConversationCursorPinsSnapshotAcrossCreationAndRejectsWrongFilter() async throws {
        let server = server()
        let first = try await server.conversationPage(archived: false, cursor: nil, limit: 1)
        XCTAssertEqual(first.items.map(\.id), ["one"])
        let cursor = try XCTUnwrap(first.nextCursor)
        let created = try await server.createConversation()
        let second = try await server.conversationPage(archived: false, cursor: cursor, limit: 1)
        XCTAssertEqual(second.items.map(\.id), ["two"])
        let fresh = try await server.conversationPage(archived: false, cursor: nil, limit: 1)
        XCTAssertEqual(fresh.items.first?.id, created.id)
        do { _ = try await server.conversationPage(archived: true, cursor: cursor, limit: 1); XCTFail("Wrong filter accepted") }
        catch {}
    }

    func testRecentMessagePageAndOlderCursorRemainStableAndConversationBound() async throws {
        let server = server()
        try await complete(server)
        let recent = try await server.messages(conversationID: "one", cursor: nil, limit: 1)
        XCTAssertEqual(recent.items.first?.role, .assistant)
        let cursor = try XCTUnwrap(recent.nextCursor)
        try await complete(server, text: "Later")
        let older = try await server.messages(conversationID: "one", cursor: cursor, limit: 1)
        XCTAssertEqual(older.items.map(\.content), ["Original"])
        XCTAssertNil(older.nextCursor)
        do { _ = try await server.messages(conversationID: "two", cursor: cursor, limit: 1); XCTFail("Cross-conversation cursor accepted") }
        catch {}
    }

    func testArchiveRetainsHistoryAndAcceptedTurnCanComplete() async throws {
        let server = server()
        let id = UUID()
        _ = try await server.submit(conversationID: "one", requestID: id, content: "Retain me")
        let archived = try await server.updateConversation(id: "one", title: nil, archived: true)
        XCTAssertTrue(archived.archived)
        _ = try await server.lookup(conversationID: "one", requestID: id)
        let completed = try await server.lookup(conversationID: "one", requestID: id)
        XCTAssertEqual(completed?.state, .completed)
        let before = try await server.messages(conversationID: "one", cursor: nil, limit: 50)
        do { _ = try await server.submit(conversationID: "one", requestID: UUID(), content: "Do not send"); XCTFail("Archived send accepted") }
        catch { XCTAssertEqual(error as? AppFailure, .archived) }
        _ = try await server.updateConversation(id: "one", title: nil, archived: false)
        let after = try await server.messages(conversationID: "one", cursor: nil, limit: 50)
        XCTAssertEqual(before.items, after.items)
    }

    func testRenameIsMetadataOnlyAndRejectsInvalidTitles() async throws {
        let server = server()
        try await complete(server)
        let before = try await server.messages(conversationID: "one", cursor: nil, limit: 50)
        let renamed = try await server.updateConversation(id: "one", title: "Renamed", archived: nil)
        XCTAssertEqual(renamed.title, "Renamed")
        let after = try await server.messages(conversationID: "one", cursor: nil, limit: 50)
        XCTAssertEqual(before.items, after.items)
        for invalid in ["  ", String(repeating: "x", count: 81), "Bad\nTitle"] {
            do { _ = try await server.updateConversation(id: "one", title: invalid, archived: nil); XCTFail("Invalid title accepted") }
            catch {}
        }
    }

    func testClientPaginatesConversationsWithoutDuplicates() async {
        let model = ShellModel(transport: server(), pageSize: 1)
        await model.load()
        XCTAssertEqual(model.conversations.count, 1)
        await model.loadMore()
        await model.loadMore()
        XCTAssertEqual(model.conversations.map(\.id), ["one", "two", "three"])
        XCTAssertNil(model.nextCursor)
    }

    func testClientRenamesArchivesAndRestoresSelectedConversation() async {
        let model = ShellModel(transport: server())
        await model.load()
        await model.rename(id: "one", title: "Renamed")
        XCTAssertEqual(model.selectedConversation?.title, "Renamed")
        await model.setArchived(id: "one", archived: true)
        XCTAssertEqual(model.selectedConversation?.archived, true)
        XCTAssertFalse(model.conversations.contains { $0.id == "one" })
        await model.load(archived: true)
        XCTAssertEqual(model.conversations.map(\.id), ["one"])
        await model.setArchived(id: "one", archived: false)
        XCTAssertTrue(model.conversations.isEmpty)
        await model.load()
        XCTAssertTrue(model.conversations.contains { $0.id == "one" })
        XCTAssertEqual(model.selectedConversation?.archived, false)
    }

    func testClientPaginatesHistoryChronologicallyAndKeepsLatestReplyVisible() async throws {
        let server = server()
        for index in 1...3 { try await complete(server, text: "Turn \(index)") }
        let state = ChatState(conversationID: "one", transport: server, recovery: MemoryMarkers(), scope: "paging", pageSize: 2)
        await state.resume()
        XCTAssertEqual(state.messages.count, 2)
        XCTAssertEqual(state.messages.last?.role, .assistant)
        await state.loadMoreMessages()
        await state.loadMoreMessages()
        XCTAssertEqual(state.messages.count, 6)
        XCTAssertEqual(state.messages.map(\.sequence), [1, 2, 3, 4, 5, 6])
        await state.send("Newest")
        await state.poll()
        await state.poll()
        XCTAssertEqual(state.messages.last?.role, .assistant)
        XCTAssertTrue(state.messages.contains { $0.content == "Newest" })
        XCTAssertEqual(Set(state.messages.map(\.id)).count, state.messages.count)
    }

    func testArchivedClientCannotDispatch() async {
        let server = server()
        let state = ChatState(conversationID: "one", transport: server, recovery: MemoryMarkers(), scope: "archive")
        state.isArchived = true
        await state.send("Do not send")
        XCTAssertFalse(state.canSend)
        let count = await server.submissionCount
        XCTAssertEqual(count, 0)
    }
}
