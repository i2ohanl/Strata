//
//  View+SlashMenuHost.swift
//  Strata
//

import SwiftUI

extension View {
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

/// Drawn by `slashMenuHost()`, not the field: inside a row, the rows after it would cover it and take its clicks.
private struct SlashMenu: View {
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
        .shadow(color: .dropShadow, radius: 10, y: 4)
        // Fixed to the body font, so a heading's menu matches a paragraph's.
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
        if isHighlighted { AnyShapeStyle(.tint.opacity(.soft)) }
        else if isHovered { AnyShapeStyle(.quaternary) }
        else { AnyShapeStyle(.clear) }
    }
}
