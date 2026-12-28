//
//  ParentAreaMenuField.swift
//  Strata
//

import SwiftUI

/// Picks the area a new one goes inside; `nil` is the top level.
struct ParentAreaMenuField: View {
    let areas: [Block]
    @Binding var selection: UUID?
    let focus: FocusState<ProjectDialogFocus?>.Binding
    @Binding var isOpen: Bool

    var body: some View {
        DialogMenuField(label: "Inside", value: areas.first { $0.id == selection }?.areaTitle ?? Self.topLevel,
                        items: items, stop: .area, focus: focus, isOpen: $isOpen)
    }

    private var items: [PopUpMenu.Item] {
        [PopUpMenu.Item(title: Self.topLevel, isSelected: selection == nil) { selection = nil }]
            + AreaMenuEntry.entries(for: areas).map { entry in
                PopUpMenu.Item(title: entry.title, isSelected: entry.id == selection) { selection = entry.id }
            }
    }

    private static let topLevel = "None (top level)"
}
