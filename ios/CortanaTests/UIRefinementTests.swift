import XCTest
@testable import Cortana

@MainActor
final class UIRefinementTests: XCTestCase {
    func testGreetingUsesLocalTimeWithMorningAfternoonEveningBoundaries() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Chicago"))
        for (hour, expected) in [(0,"evening"),(4,"evening"),(5,"morning"),(11,"morning"),(12,"afternoon"),(16,"afternoon"),(17,"evening"),(23,"evening")] {
            let date = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: hour)))
            XCTAssertEqual(LocalGreeting.text(at: date, calendar: calendar), "Good \(expected), Travis.")
        }
        let date = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: 11)))
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))
        XCTAssertEqual(LocalGreeting.text(at: date, calendar: calendar), "Good evening, Travis.", "Use the supplied local time zone, not a fixed server zone")
    }

    func testContinuationStopsAfterSubmissionEvenWhenARejectedTurnRemovesItsRow() async throws {
        let state = ChatState(conversationID: "current", transport: RejectedRefinementTransport(), recovery: MemoryMarkers(), scope: "owner")
        await state.send("   ")
        XCTAssertFalse(state.hasSubmittedMessage, "Invalid unsent input must not hide continuation")
        await state.send("A synthetic request")
        XCTAssertTrue(state.hasSubmittedMessage)
        XCTAssertTrue(state.messages.isEmpty, "A definitive preaccept rejection still removes the provisional row")
        await state.resume()
        XCTAssertTrue(state.hasSubmittedMessage, "Foregrounding must not restore the indicator")
        let relaunched = ChatState(conversationID: "current", transport: RejectedRefinementTransport(), recovery: MemoryMarkers(), scope: "owner")
        XCTAssertFalse(relaunched.hasSubmittedMessage, "This display-only flag must not persist across process lifetime")
    }

    func testSeparateIntendedRequestsKeepIndependentTracking() async throws {
        let model = ShellModel(transport: MockAppTransport(), activeStore: MemoryActiveStore(), recovery: MemoryMarkers())
        await model.createConversation()
        await model.chat?.send("Synthetic old request")
        let oldID = try XCTUnwrap(model.chat?.marker?.requestID)
        await model.createConversation(confirmed: true)
        await model.chat?.send("Synthetic current request")
        let currentID = try XCTUnwrap(model.chat?.marker?.requestID)
        XCTAssertEqual(Set(model.outstandingIDs), [oldID, currentID])
        XCTAssertNotEqual(oldID, currentID)
    }

    func testFreshSyntheticProviderLosesOldExecutionButKeepsItsOriginalTracking() async throws {
        let store = MemoryActiveStore(), markers = MemoryMarkers(), oldProvider = MockAppTransport()
        let first = ShellModel(transport: oldProvider, activeStore: store, recovery: markers)
        await first.createConversation()
        await first.chat?.send("Synthetic interrupted request")
        let original = try XCTUnwrap(first.chat?.marker)
        await first.createConversation(confirmed: true)
        let activeID = try XCTUnwrap(store.record?.conversationID)
        let newProvider = MockAppTransport(conversationIDs: [activeID])
        let relaunched = ShellModel(transport: newProvider, activeStore: store, recovery: markers)
        await relaunched.resume()
        XCTAssertEqual(relaunched.notices.first?.kind, .uncertain)
        XCTAssertEqual(markers.records, [original])
        relaunched.dismissNotice(original.requestID)
        await relaunched.pollOutstanding()
        XCTAssertTrue(relaunched.notices.isEmpty)
        XCTAssertEqual(markers.records.map(\.requestID), [original.requestID])
        XCTAssertEqual(relaunched.outstandingIDs, [original.requestID])
        let submissions = await newProvider.submissionCount
        XCTAssertEqual(submissions, 0)
        XCTAssertTrue(try XCTUnwrap(relaunched.chat).messages.isEmpty)
    }
}

private struct RejectedRefinementTransport: AppTransport {
    func submit(conversationID: String, requestID: UUID, content: String) async throws -> Execution { throw AppFailure.busy }
}
