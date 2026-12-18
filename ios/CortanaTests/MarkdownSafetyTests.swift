import XCTest
@testable import Cortana

final class MarkdownSafetyTests: XCTestCase {
    func testHTTPSDestinationIsParsedAndNeverEnriched() throws {
        let raw = "https://example.com/path?q=sample#section"
        let destination = try XCTUnwrap(ExternalLinkPolicy.destination(raw))
        XCTAssertEqual(destination.hostname, "example.com")
        XCTAssertEqual(destination.url.absoluteString, raw)
    }

    func testUnsupportedMalformedAndCredentialBearingLinksAreBlocked() {
        for raw in ["http://example.com", "javascript:alert(1)", "file:///private/tmp/data", "data:text/html,example", "tel:123", "/relative", "https://", "https://user:password@example.com", "https://example.com\n.evil.test", "https:\\evil.test"] {
            XCTAssertNil(ExternalLinkPolicy.destination(raw), "Unsafe URL accepted")
        }
    }

    func testHeadingsListsInlineStylesAndCodeArePreserved() {
        let doc = MarkdownDocument("# Heading\n\nNormal **bold** *italic* `inline`.\n\n- First\n  - Nested\n\n2. Ordered\n\n```swift\nprint(\"literal\")\n```")
        XCTAssertTrue(doc.blocks.contains { $0.kind == .heading(1) })
        XCTAssertTrue(doc.blocks.contains { $0.kind == .listItem(marker: "•", depth: 1) })
        XCTAssertTrue(doc.blocks.contains { $0.kind == .listItem(marker: "2.", depth: 0) })
        XCTAssertTrue(doc.blocks.contains { $0.kind == .code && String($0.text.characters).contains("print(\"literal\")") })
        let intents = doc.blocks.flatMap { $0.text.runs.compactMap(\.inlinePresentationIntent) }
        XCTAssertTrue(intents.contains { $0.contains(.stronglyEmphasized) })
        XCTAssertTrue(intents.contains { $0.contains(.emphasized) })
        XCTAssertTrue(intents.contains { $0.contains(.code) })
    }

    func testTablesRetainCellsAndInlineFormatting() throws {
        let doc = MarkdownDocument("| Time | Event |\n| :--- | ---: |\n| 2 PM | **Check-in** |")
        let table = try XCTUnwrap(doc.blocks.first { $0.kind == .table })
        XCTAssertEqual(table.rows.map { $0.map { String($0.characters) } }, [["Time", "Event"], ["2 PM", "Check-in"]])
        XCTAssertTrue(table.rows[1][1].runs.contains { $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true })
    }

    func testHTMLAndImagesRemainInertAndResourceAttributesAreRemoved() {
        let doc = MarkdownDocument("<script>alert('sample')</script>\n\n<img src=\"https://tracker.example/image.png\">\n\n[![alt](https://tracker.example/image.png)](https://tracker.example/click)")
        XCTAssertFalse(doc.blocks.isEmpty)
        XCTAssertTrue(doc.blocks.map { String($0.text.characters) }.joined().contains("alt"))
        for block in doc.blocks {
            for run in block.text.runs {
                XCTAssertNil(run.imageURL)
                XCTAssertNil(run.link)
            }
        }
    }

    func testLinkLabelCannotDisguiseConfirmedHostAndUnsupportedSchemesLoseLinkAttribute() throws {
        let doc = MarkdownDocument("[Trusted bank](https://evil.example/path) [Bad](javascript:alert)")
        let links = doc.blocks.flatMap { $0.text.runs.compactMap(\.link) }
        XCTAssertEqual(links.count, 1)
        let destination = try XCTUnwrap(links.first.flatMap { ExternalLinkPolicy.destination($0.absoluteString) })
        XCTAssertEqual(destination.hostname, "evil.example")
    }

    func testFencedCodeDoesNotBecomeAnActiveLinkOrHTML() throws {
        let raw = "<img src='https://tracker.example'> [link](https://example.com)"
        let block = try XCTUnwrap(MarkdownDocument("```\n" + raw + "\n```").blocks.first)
        XCTAssertEqual(block.kind, .code)
        XCTAssertTrue(String(block.text.characters).contains(raw))
        XCTAssertTrue(block.text.runs.allSatisfy { $0.link == nil && $0.imageURL == nil })
    }
}
