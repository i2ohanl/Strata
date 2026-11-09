//
//  ItemTypeBar.swift
//  Strata
//

import SwiftUI

struct ItemTypeBar: View {
    @Binding var selection: CalendarItemDraft.ItemType
    let accent: Color
    /// An item being edited keeps its type, so only that one is shown.
    var types = CalendarItemDraft.ItemType.allCases

    private let shape = RoundedRectangle(cornerRadius: 6)

    var body: some View {
        HStack(spacing: 0) {
            ForEach(types, id: \.self) { type in
                let isSelected = type == selection
                Button {
                    selection = type
                } label: {
                    Text(type.label)
                        .font(.body.weight(isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? AnyShapeStyle(accent.onFill) : AnyShapeStyle(.secondary))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(isSelected ? AnyShapeStyle(accent) : AnyShapeStyle(.clear), in: shape)
                        .contentShape(shape)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        // Behind the cells, so the selected one covers the border rather than being outlined by it.
        .background {
            shape.fill(.fieldFill)
            shape.strokeBorder(.fieldBorder)
        }
    }
}
