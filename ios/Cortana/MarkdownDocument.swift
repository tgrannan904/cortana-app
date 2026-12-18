import Foundation

struct MarkdownBlock: Identifiable, Equatable {
    enum Kind: Equatable { case paragraph, heading(Int), listItem(marker: String, depth: Int), code, quote, table }
    let id: Int
    var kind: Kind
    var text: AttributedString
    var rows: [[AttributedString]] = []
    var alignments: [PresentationIntent.TableColumn.Alignment] = []
}

struct MarkdownDocument {
    private(set) var blocks: [MarkdownBlock] = []

    init(_ source: String) {
        // Parse strings only. Never use Foundation's URL/content-loading initializers.
        guard let parsed = try? AttributedString(markdown: source, options: .init(allowsExtendedAttributes: false)) else {
            blocks = [MarkdownBlock(id: 0, kind: .paragraph, text: AttributedString(source))]
            return
        }
        // Foundation flattens linked-image alt text to an ordinary NSLink. Keep those
        // recognized image-labelled destinations inert too; code text stays untouched.
        let imageLinks = Self.imageLabelledDestinations(source)
        var tables: [Int: Int] = [:]
        var rows: [Int: [Int: Int]] = [:]
        var literalID = -1
        for run in parsed.runs {
            let components = run.presentationIntent?.components ?? []
            var piece = AttributedString(parsed[run.range])
            let wasImage = run.imageURL != nil
            piece.imageURL = nil
            piece.presentationIntent = nil
            if wasImage || run.link.map({ imageLinks.contains($0.absoluteString) }) == true || run.link.flatMap({ ExternalLinkPolicy.destination($0.absoluteString) }) == nil {
                piece.link = nil
            }
            if let table = components.first(where: { if case .table = $0.kind { return true }; return false }),
               let cell = components.first(where: { if case .tableCell = $0.kind { return true }; return false }),
               let row = components.first(where: { if case .tableRow = $0.kind { return true }; return $0.kind == .tableHeaderRow }),
               case let .tableCell(columnIndex) = cell.kind,
               case let .table(columns) = table.kind {
                if tables[table.identity] == nil {
                    tables[table.identity] = blocks.count
                    blocks.append(MarkdownBlock(id: table.identity, kind: .table, text: AttributedString(""), alignments: columns.map(\.alignment)))
                }
                guard let index = tables[table.identity] else { continue }
                if rows[table.identity]?[row.identity] == nil {
                    rows[table.identity, default: [:]][row.identity] = blocks[index].rows.count
                    blocks[index].rows.append([])
                }
                guard let rowIndex = rows[table.identity]?[row.identity] else { continue }
                while blocks[index].rows[rowIndex].count <= columnIndex { blocks[index].rows[rowIndex].append(AttributedString("")) }
                blocks[index].rows[rowIndex][columnIndex] += piece
            } else {
                let identity = components.first?.identity ?? literalID
                if components.isEmpty { literalID -= 1 }
                let kind = Self.kind(components)
                if kind == .code { piece.link = nil }
                if blocks.last?.id == identity { blocks[blocks.count - 1].text += piece }
                else { blocks.append(MarkdownBlock(id: identity, kind: kind, text: piece)) }
            }
        }
    }

    private static func imageLabelledDestinations(_ source: String) -> Set<String> {
        let pattern = #"\[!\[[^\]]*\]\([^)]*\)\]\(([^)\s]+)\)"#
        guard let expression = try? NSRegularExpression(pattern: pattern) else { return [] }
        return Set(expression.matches(in: source, range: NSRange(source.startIndex..., in: source)).compactMap { match in
            guard let range = Range(match.range(at: 1), in: source) else { return nil }
            return URL(string: String(source[range]))?.absoluteString
        })
    }

    private static func kind(_ components: [PresentationIntent.IntentType]) -> MarkdownBlock.Kind {
        for component in components {
            if case let .header(level) = component.kind { return .heading(level) }
            if case .codeBlock = component.kind { return .code }
        }
        let lists = components.filter { $0.kind == .orderedList || $0.kind == .unorderedList }
        if let item = components.first(where: { if case .listItem = $0.kind { return true }; return false }),
           case let .listItem(ordinal) = item.kind {
            return .listItem(marker: lists.first?.kind == .orderedList ? "\(ordinal)." : "•", depth: max(0, lists.count - 1))
        }
        if components.contains(where: { $0.kind == .blockQuote }) { return .quote }
        return .paragraph
    }
}
