//
//  AreaMenuItems.swift
//  Strata
//

import SwiftUI

/// The inside of every Area menu: the areas, sub-areas indented and the current one ticked, then "New area…".
struct AreaMenuItems: View {
    let areas: [Block]
    @Binding var selection: UUID
    var onNewArea: () -> Void

    var body: some View {
        Picker("Area", selection: $selection) {
            ForEach(AreaMenuEntry.entries(for: areas)) { entry in
                Text(entry.title).tag(entry.id)
            }
        }
        .pickerStyle(.inline)
        .labelsHidden()

        Divider()

        Button("New area…", action: onNewArea)
    }
}
