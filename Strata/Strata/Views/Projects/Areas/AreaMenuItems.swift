//
//  AreaMenuItems.swift
//  Strata
//

import SwiftUI

/// The inside of every Area menu: the areas, the current one ticked, then "New area…".
struct AreaMenuItems: View {
    let areas: [Block]
    @Binding var selection: UUID
    var onNewArea: () -> Void

    var body: some View {
        Picker("Area", selection: $selection) {
            ForEach(areas) { area in
                Text(area.areaTitle ?? "").tag(area.id)
            }
        }
        .pickerStyle(.inline)
        .labelsHidden()

        Divider()

        Button("New area…", action: onNewArea)
    }
}
