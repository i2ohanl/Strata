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
    /// `nil` outside the calendar, and for an area with nothing to show.
    var filterState: CalendarFilterState?
    var isHighlighted = false
    @Binding var isRenaming: Bool
    var onToggle: () -> Void
    var onRename: (String) -> Void
    var onDelete: () -> Void
    var onNewAreaInside: () -> Void = {}
    var onSetShown: (Bool) -> Void = { _ in }

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 6) {
            AreaChevron(isExpanded: isExpanded)
                .accessibilityHidden(true)
            if isRenaming {
                AreaNameField(initialName: title, onSave: { name in
                    isRenaming = false
                    onRename(name)
                }, onCancel: { isRenaming = false })
            } else {
                // On the name, not the row: there it would also replace the checkbox's own press.
                Text(title)
                    .lineLimit(1)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction(.default, onToggle)
                    .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
            }
            Spacer(minLength: 0)
            if let filterState {
                CalendarFilterCheckbox(color: .areaCheckbox, state: filterState, onSet: onSetShown)
                    .opacity(showsCheckbox(for: filterState) ? 1 : 0)
            }
        }
        .sidebarRowBox(isHovered: isHovered, isHighlighted: isHighlighted)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .pointerStyle(.link)
        .onTapGesture { if !isRenaming { onToggle() } }
        .selectionDisabled()
        .contextMenu {
            if !isFixed {
                Button("New Area Inside", action: onNewAreaInside)
                Divider()
                Button("Rename") { isRenaming = true }
                Button("Delete…", action: onDelete)
                    .disabled(!isEmpty)
            }
        }
    }

    /// Hidden at rest while open, so it isn't taken for one of the projects' checkboxes.
    private func showsCheckbox(for state: CalendarFilterState) -> Bool {
        isHovered || isHighlighted || (!isExpanded && state != .none)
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
