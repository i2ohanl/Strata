//
//  AreaMenuField.swift
//  Strata
//

import SwiftUI

/// Picks an area, or turns into a field for a new one's name. Nothing is saved from here.
struct AreaMenuField: View {
    let areas: [Block]
    @Binding var selection: UUID
    /// `nil` while the menu shows.
    @Binding var newAreaName: String?
    let focus: FocusState<ProjectDialogFocus?>.Binding
    @Binding var isOpen: Bool

    private var isNaming: Bool { focus.wrappedValue == .newAreaName }

    var body: some View {
        if newAreaName != nil {
            DialogFormField(label: "New area") {
                TextField("Area name", text: Binding(get: { newAreaName ?? "" }, set: { newAreaName = $0 }))
                    .textFieldStyle(.plain)
                    .focused(focus, equals: .newAreaName)
                    .dialogFieldFocus(isNaming)
                    .onKeyPress(.escape) {
                        newAreaName = nil
                        // Once the menu is back to take it.
                        DispatchQueue.main.async { focus.wrappedValue = .area }
                        return .handled
                    }
                    .onChange(of: isNaming) { _, focused in
                        if !focused, newAreaName?.trimmedOrNil == nil { newAreaName = nil }
                    }
                    // The closing menu takes focus back after this appears.
                    .onAppear { DispatchQueue.main.async { focus.wrappedValue = .newAreaName } }
                    .accessibilityLabel("New area name")
            }
        } else {
            DialogMenuField(label: "Area", value: areas.first { $0.id == selection }?.areaTitle ?? "",
                            items: items, stop: .area, focus: focus, isOpen: $isOpen)
        }
    }

    private var items: [PopUpMenu.Item] {
        AreaMenuEntry.entries(for: areas).map { entry in
            PopUpMenu.Item(title: entry.title, isSelected: entry.id == selection) { selection = entry.id }
        } + [PopUpMenu.Item(title: "New area…", startsSection: true) { newAreaName = "" }]
    }
}
