//
//  SlashCommand.swift
//  Strata
//

import Foundation

/// What the slash menu offers: the block types with words. Notes aren't
/// here until the note page exists.
enum SlashCommand: CaseIterable, Identifiable {
    case text
    case header2
    case todo

    var id: Self { self }

    var title: String {
        switch self {
        case .text: "Text"
        case .header2: "Heading 2"
        case .todo: "To-do"
        }
    }

    var symbol: String {
        switch self {
        case .text: "text.alignleft"
        case .header2: "h.square"
        case .todo: "checkmark.square"
        }
    }

    /// A fresh, empty block of this type.
    var emptyPayload: BlockPayload {
        switch self {
        case .text: .text(TextContent(text: ""))
        case .header2: .header2(Header2Content(text: ""))
        case .todo: .todo(TodoContent(text: ""))
        }
    }

    /// The words a query can start — the title's, and the short names
    /// people type, so "/h2" and "/todo" both land.
    private var names: [String] {
        switch self {
        case .text: ["text", "plain", "paragraph"]
        case .header2: ["heading 2", "h2", "header 2"]
        case .todo: ["to-do", "todo", "checkbox"]
        }
    }

    /// The commands whose names begin with `query`, in menu order. An empty
    /// query — just "/" — matches them all.
    static func matching(_ query: String) -> [SlashCommand] {
        let query = query.lowercased()
        return allCases.filter { command in
            command.names.contains { $0.hasPrefix(query) }
        }
    }
}
