//
//  SlashMenu.swift
//  Strata
//

import SwiftUI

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
    var emptyKind: BlockKind {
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

/// The list under a block while a "/" command is being typed. The field
/// owns the state — what's typed and which row is highlighted — and the
/// keys; this only draws it, and turns a click into a choice.
///
/// It isn't drawn by the field. It hangs below the block, over the blocks
/// after it, and anything drawn inside one row sits under the rows that
/// follow — they'd cover it and take its clicks. So the field publishes a
/// `SlashMenuRequest` saying where it is, and the list draws the menu over
/// everything with `slashMenuHost()`.
struct SlashMenu: View {
    let commands: [SlashCommand]
    let highlighted: SlashCommand
    var onChoose: (SlashCommand) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(commands) { command in
                SlashMenuRow(command: command, isHighlighted: command == highlighted) {
                    onChoose(command)
                }
            }
        }
        .padding(4)
        .frame(width: 220)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.separator))
        .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
        // Fixed to the body font, whatever the block it opens from — a
        // heading's menu is the same size as a paragraph's.
        .font(.body)
        .fontWeight(.regular)
    }
}

private struct SlashMenuRow: View {
    let command: SlashCommand
    let isHighlighted: Bool
    var action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: command.symbol)
                    .foregroundStyle(.secondary)
                    .frame(width: 18)
                Text(command.title)
                    .foregroundStyle(.primary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(background, in: RoundedRectangle(cornerRadius: 5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
    }

    private var background: AnyShapeStyle {
        if isHighlighted { AnyShapeStyle(.tint.opacity(0.25)) }
        else if isHovered { AnyShapeStyle(.quaternary) }
        else { AnyShapeStyle(.clear) }
    }
}


/// A field asking for the slash menu: its bounds, and what to show.
struct SlashMenuRequest {
    let bounds: Anchor<CGRect>
    let commands: [SlashCommand]
    let highlighted: SlashCommand
    let onChoose: (SlashCommand) -> Void
}

struct SlashMenuPreference: PreferenceKey {
    static var defaultValue: SlashMenuRequest? { nil }

    /// Only the field with focus asks, so there's at most one.
    static func reduce(value: inout SlashMenuRequest?, nextValue: () -> SlashMenuRequest?) {
        value = value ?? nextValue()
    }
}

extension View {
    /// Draws the slash menu a field below this view has asked for, over
    /// everything else here, just under that field.
    func slashMenuHost() -> some View {
        overlayPreferenceValue(SlashMenuPreference.self, alignment: .topLeading) { request in
            GeometryReader { proxy in
                if let request {
                    let field = proxy[request.bounds]
                    SlashMenu(commands: request.commands,
                              highlighted: request.highlighted,
                              onChoose: request.onChoose)
                        .fixedSize()
                        .offset(x: field.minX, y: field.maxY + 4)
                }
            }
        }
    }
}
