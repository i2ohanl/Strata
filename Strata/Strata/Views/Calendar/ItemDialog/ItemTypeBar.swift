//
//  ItemTypeBar.swift
//  Strata
//

import SwiftUI

/// The tabs across the top of the item dialog: three equal cells, the
/// selected one filled with `accent` like the dialog's primary button.
///
/// Drawn to the same measure as the fields below it — flush with their
/// edges, the same height and the same corner radius — so the dialog's
/// left and right edges run straight down.
struct ItemTypeBar: View {
    @Binding var selection: CalendarItemDraft.ItemType
    let accent: Color

    private let shape = RoundedRectangle(cornerRadius: 6)

    var body: some View {
        HStack(spacing: 0) {
            ForEach(CalendarItemDraft.ItemType.allCases, id: \.self) { type in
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
        // Behind the cells, so the selected one covers the border rather
        // than being outlined by it.
        .background {
            shape.fill(.quaternary.opacity(0.5))
            shape.strokeBorder(.gray.opacity(0.45))
        }
    }
}
