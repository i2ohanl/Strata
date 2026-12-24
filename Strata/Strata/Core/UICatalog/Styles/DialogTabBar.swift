//
//  DialogTabBar.swift
//  Strata
//

import SwiftUI

struct DialogTabBar<Tab: Hashable>: View {
    let tabs: [Tab]
    @Binding var selection: Tab
    let accent: Color
    /// Cmd-1 for the first tab, Cmd-2 for the second, and so on.
    var hasNumberShortcuts = false
    let label: (Tab) -> String

    private let shape = RoundedRectangle(cornerRadius: 6)

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(tabs.enumerated()), id: \.element) { index, tab in
                let isSelected = tab == selection
                Button {
                    selection = tab
                } label: {
                    Text(label(tab))
                        .font(.body.weight(isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? AnyShapeStyle(accent.onFill) : AnyShapeStyle(.secondary))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(isSelected ? AnyShapeStyle(accent) : AnyShapeStyle(.clear), in: shape)
                        .contentShape(shape)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(hasNumberShortcuts ? Self.numberShortcut(index + 1) : nil)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        // Behind the cells, so the selected one covers the border rather than being outlined by it.
        .background {
            shape.fill(.fieldFill)
            shape.strokeBorder(.fieldBorder)
        }
    }

    private static func numberShortcut(_ number: Int) -> KeyboardShortcut {
        KeyboardShortcut(KeyEquivalent(Character("\(number)")), modifiers: .command)
    }
}
