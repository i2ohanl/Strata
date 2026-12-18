//
//  AreaRow.swift
//  Strata
//

import SwiftUI

/// Laid out like `ProjectRow`, with a chevron where the project's colour bar is.
struct AreaRow: View {
    let title: String
    let isExpanded: Bool
    /// Other projects has no menu: it can't be renamed or deleted.
    let isFixed: Bool
    let isEmpty: Bool
    @Binding var isRenaming: Bool
    var onToggle: () -> Void
    var onRename: (String) -> Void
    var onDelete: () -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 6) {
            AreaChevron(isExpanded: isExpanded)
            if isRenaming {
                AreaNameField(initialName: title, onSave: { name in
                    isRenaming = false
                    onRename(name)
                }, onCancel: { isRenaming = false })
            } else {
                Text(title)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 6)
        .background(isHovered ? Color.rowHoverHighlight : .clear, in: RoundedRectangle(cornerRadius: 6))
        .padding(.horizontal, -6)
        .padding(.vertical, -4)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .pointerStyle(.link)
        .onTapGesture { if !isRenaming { onToggle() } }
        .selectionDisabled()
        .contextMenu {
            if !isFixed {
                Button("Rename") { isRenaming = true }
                Button("Delete…", action: onDelete)
                    .disabled(!isEmpty)
            }
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { if !isRenaming { onToggle() } }
        .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
    }
}

/// As wide as `ProjectRow`'s colour bar, so names line up.
private struct AreaChevron: View {
    let isExpanded: Bool

    var body: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(.secondary)
            .rotationEffect(.degrees(isExpanded ? 90 : 0))
            .frame(width: 10, height: 19)
    }
}
