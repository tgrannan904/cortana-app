import XCTest
@testable import Cortana

@MainActor
final class ShellTests: XCTestCase {
    func testLoadsInjectedConversationsAndSelectsFirst() async {
        let expected = Conversation(id: "injected", title: "Injected conversation")
        let model = ShellModel(transport: MockAppTransport(seed: [expected]))
        await model.load()
        XCTAssertEqual(model.conversations, [expected])
        XCTAssertEqual(model.selectedConversation, expected)
        XCTAssertFalse(model.isLoading)
        XCTAssertNil(model.errorMessage)
    }

    func testEmptyListDoesNotFabricateAConversation() async {
        let model = ShellModel(transport: MockAppTransport(seed: []))
        await model.load()
        XCTAssertTrue(model.conversations.isEmpty)
        XCTAssertNil(model.selectedConversation)
        XCTAssertNil(model.errorMessage)
    }

    func testNewConversationIsSelectedAndExistingConversationIsRetained() async {
        let existing = Conversation(id: "existing", title: "Existing conversation")
        let transport = MockAppTransport(seed: [existing])
        let model = ShellModel(transport: transport)
        await model.load()
        await model.createConversation()
        XCTAssertEqual(model.conversations.count, 2)
        XCTAssertEqual(model.selectedConversation?.title, "New conversation")
        XCTAssertNotEqual(model.selectedConversation?.id, existing.id)
        XCTAssertEqual(model.conversations.last, existing)
        let serverList = try? await transport.listConversations()
        XCTAssertEqual(serverList, model.conversations)
    }

    func testCanReopenAnExistingConversation() async {
        let first = Conversation(id: "one", title: "First conversation")
        let second = Conversation(id: "two", title: "Second conversation")
        let model = ShellModel(transport: MockAppTransport(seed: [first, second]))
        await model.load()
        model.openConversation(id: second.id)
        XCTAssertEqual(model.selectedConversation, second)
    }

    func testUnknownIDDoesNotReplaceSelectedConversation() async {
        let first = Conversation(id: "one", title: "First conversation")
        let model = ShellModel(transport: MockAppTransport(seed: [first]))
        await model.load()
        model.openConversation(id: "unrecognized")
        XCTAssertEqual(model.selectedConversation, first)
        XCTAssertNotNil(model.errorMessage)
    }

    func testLoadFailureShowsSafeErrorWithoutFabricatingData() async {
        let model = ShellModel(transport: FailingTransport())
        await model.load()
        XCTAssertTrue(model.conversations.isEmpty)
        XCTAssertNil(model.selectedConversation)
        XCTAssertEqual(model.errorMessage, "Could not load preview conversations. Try again.")
        XCTAssertFalse(model.isLoading)
    }

    func testCreateFailureDoesNotClaimSuccessOrExposeUnderlyingError() async {
        let model = ShellModel(transport: FailingTransport())
        await model.createConversation()
        XCTAssertTrue(model.conversations.isEmpty)
        XCTAssertNil(model.selectedConversation)
        XCTAssertEqual(model.errorMessage, "Could not create a preview conversation. Try again.")
    }

    func testMockConversationIDsAreDistinctAndTitlesDoNotNeedContent() async throws {
        let transport = MockAppTransport(seed: [])
        let first = try await transport.createConversation()
        let second = try await transport.createConversation()
        XCTAssertNotEqual(first.id, second.id)
        XCTAssertNotNil(UUID(uuidString: first.id))
        XCTAssertEqual(first.title, "New conversation")
        XCTAssertEqual(second.title, "New conversation")
    }

    func testIndependentMockInstancesDoNotPersistConversationState() async throws {
        let first = MockAppTransport(seed: [])
        _ = try await first.createConversation()
        let second = MockAppTransport(seed: [])
        let secondList = try await second.listConversations()
        XCTAssertTrue(secondList.isEmpty)
    }

    func testSyntheticContractConversationsDecode() throws {
        struct Fixture: Decodable {
            struct Page: Decodable { let items: [Conversation] }
            let conversations: Page
        }
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "app-api", withExtension: "json"))
        let fixture = try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
        XCTAssertEqual(fixture.conversations.items.map(\.title), ["Afternoon schedule", "Friday preparation"])
        XCTAssertEqual(fixture.conversations.items.map(\.id), ["sample-afternoon", "sample-friday"])
    }
}

private struct FailingTransport: AppTransport {
    struct Failure: Error {}
    func listConversations() async throws -> [Conversation] { throw Failure() }
    func createConversation() async throws -> Conversation { throw Failure() }
}
