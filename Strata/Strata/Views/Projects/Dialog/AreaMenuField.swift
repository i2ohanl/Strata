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
    var isNaming: FocusState<Bool>.Binding

    var body: some View {
        if newAreaName != nil {
            TextField("New area name", text: Binding(get: { newAreaName ?? "" }, set: { newAreaName = $0 }))
                .focused(isNaming)
                .dialogField(focused: isNaming.wrappedValue)
                .onKeyPress(.escape) {
                    newAreaName = nil
                    return .handled
                }
                .onChange(of: isNaming.wrappedValue) { _, focused in
                    if !focused, newAreaName?.trimmedOrNil == nil { newAreaName = nil }
                }
                // The closing menu takes focus back after this appears.
                .onAppear { DispatchQueue.main.async { isNaming.wrappedValue = true } }
                .accessibilityLabel("New area name")
        } else {
            Menu {
                AreaMenuItems(areas: areas, selection: $selection) { newAreaName = "" }
            } label: {
                HStack(spacing: 6) {
                    Text(areas.first { $0.id == selection }?.areaTitle ?? "")
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .fieldBox()
                .contentShape(Rectangle())
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .accessibilityLabel("Area")
        }
    }
}
