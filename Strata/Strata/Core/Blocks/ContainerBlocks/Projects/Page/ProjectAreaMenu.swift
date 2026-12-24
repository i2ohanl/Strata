//
//  ProjectAreaMenu.swift
//  Strata
//

import SwiftUI

/// The project's area in small grey text. Clicking it offers the others, or a field to name a new one.
struct ProjectAreaMenu: View {
    let areas: [Block]
    let areaID: UUID
    @Binding var isNaming: Bool
    var onMove: (AreaChoice) -> Void

    @State private var isHovered = false

    var body: some View {
        Group {
            if isNaming {
                AreaNameField(initialName: "", onSave: { name in
                    isNaming = false
                    if let name = name.trimmedOrNil { onMove(.new(name)) }
                }, onCancel: { isNaming = false })
                .frame(maxWidth: 240)
            } else {
                Menu {
                    AreaMenuItems(
                        areas: areas,
                        selection: Binding(get: { areaID }, set: { onMove(.existing($0)) }),
                        onNewArea: { isNaming = true })
                } label: {
                    Text(areas.first { $0.id == areaID }?.areaTitle ?? "")
                        .lineLimit(1)
                        .foregroundStyle(isHovered ? .primary : .secondary)
                        .contentShape(Rectangle())
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .fixedSize()
                .onHover { isHovered = $0 }
                .pointerStyle(.link)
                .help("Move to another area")
                .accessibilityLabel("Area")
            }
        }
        .font(.callout)
    }
}
