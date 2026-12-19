//
//  ParentAreaMenuField.swift
//  Strata
//

import SwiftUI

/// Picks the area a new one goes inside; `nil` is the top level.
struct ParentAreaMenuField: View {
    let areas: [Block]
    @Binding var selection: UUID?

    var body: some View {
        Menu {
            Picker("Inside", selection: $selection) {
                Text(Self.topLevel).tag(UUID?.none)
                ForEach(AreaMenuEntry.entries(for: areas)) { entry in
                    Text(entry.title).tag(Optional(entry.id))
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            MenuFieldLabel(text: areas.first { $0.id == selection }?.areaTitle ?? Self.topLevel)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .accessibilityLabel("Inside")
    }

    private static let topLevel = "None"
}
