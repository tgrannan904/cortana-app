import SwiftUI
import UIKit

struct MarkdownView: View {
    private let document: MarkdownDocument
    @State private var destination: ExternalDestination?

    init(_ content: String) { document = MarkdownDocument(content) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(document.blocks) { block in
                blockView(block)
            }
            ForEach(links) { link in
                Button { destination = link.destination } label: {
                    Label(link.label, systemImage: "arrow.up.right.square")
                        .font(.subheadline).foregroundStyle(PreviewTheme.accent)
                }
                .accessibilityIdentifier("external-link-\(link.destination.hostname)")
            }
        }
        .textSelection(.enabled)
        .alert("Open \(destination?.hostname ?? "external link")?",
                            isPresented: Binding(get: { destination != nil }, set: { if !$0 { destination = nil } }),
                            presenting: destination) { confirmed in
            Button("Open in browser") {
                // The system receives only this explicitly confirmed URL. No headers or context.
                UIApplication.shared.open(confirmed.url)
                destination = nil
            }
            Button("Cancel", role: .cancel) { destination = nil }
        } message: { confirmed in
            Text(verbatim: confirmed.url.absoluteString)
        }
    }

    // Never give Text an automatically actionable URL, including via its context menu.
    private func inertText(_ value: AttributedString) -> Text {
        var inert = value
        for run in value.runs {
            inert[run.range].link = nil
            inert[run.range].imageURL = nil
        }
        return Text(inert)
    }

    @ViewBuilder
    private func blockView(_ block: MarkdownBlock) -> some View {
        switch block.kind {
        case .heading(let level):
            inertText(block.text).font(level == 1 ? .title2.bold() : level == 2 ? .title3.bold() : .headline)
        case .code:
            ScrollView(.horizontal) {
                Text(verbatim: String(block.text.characters)).font(.system(.callout, design: .monospaced)).padding(12)
            }
            .background(PreviewTheme.soft, in: RoundedRectangle(cornerRadius: 10))
        case .listItem(let marker, let depth):
            HStack(alignment: .top, spacing: 8) {
                Text(marker).foregroundStyle(PreviewTheme.secondary)
                inertText(block.text)
            }
            .padding(.leading, CGFloat(min(depth, 16) * 12))
        case .quote:
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 1).fill(PreviewTheme.accent).frame(width: 2)
                inertText(block.text).foregroundStyle(PreviewTheme.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        case .table:
            tableView(block)
        case .paragraph:
            inertText(block.text)
        }
    }

    private func tableView(_ block: MarkdownBlock) -> some View {
        ScrollView(.horizontal) {
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                ForEach(block.rows.indices, id: \.self) { row in
                    GridRow(alignment: .top) {
                        ForEach(block.rows[row].indices, id: \.self) { column in
                            inertText(block.rows[row][column])
                                .font(row == 0 ? .subheadline.weight(.semibold) : .subheadline)
                                .frame(minWidth: 80, alignment: column < block.alignments.count && block.alignments[column] == .right ? .trailing : .leading)
                                .padding(.vertical, 6)
                        }
                    }
                }
            }
        }
    }

    private struct LinkReference: Identifiable {
        let destination: ExternalDestination
        let label: String
        var id: String { destination.url.absoluteString }
    }
    private var links: [LinkReference] {
        var result: [LinkReference] = []
        var seen: Set<URL> = []
        for block in document.blocks {
            for text in [block.text] + block.rows.flatMap({ $0 }) {
                for run in text.runs {
                    guard let url = run.link, let safe = ExternalLinkPolicy.destination(url.absoluteString), seen.insert(safe.url).inserted else { continue }
                    result.append(LinkReference(destination: safe, label: String(text[run.range].characters)))
                }
            }
        }
        return result
    }
}
