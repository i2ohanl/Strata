//
//  ItemBandTitle.swift
//  Strata
//

import SwiftUI

/// The item's title, typed on its band, with a done circle in front of a task's.
struct ItemBandTitle: View {
    @Binding var draft: CalendarItemDraft
    var isDone = false
    let color: Color
    var size = DialogBandTitle.Size.dialog
    let focus: FocusState<ItemDialogFocus?>.Binding

    var body: some View {
        HStack(spacing: size == .dialog ? 12 : 10) {
            if draft.type == .task {
                doneMark
            }
            let field = DialogBandTitle(placeholder: draft.untitledName, text: $draft.title, size: size)
                .focused(focus, equals: .title)
            if isDone {
                field.foregroundStyle(.secondary)
            } else {
                field
            }
        }
    }

    private var doneMark: some View {
        Circle()
            .fill(isDone ? color : .clear)
            .strokeBorder(color, lineWidth: 2)
            .overlay {
                if isDone {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(color.onFill)
                }
            }
            .frame(width: size == .dialog ? 20 : 17, height: size == .dialog ? 20 : 17)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Done")
            .accessibilityHidden(!isDone)
    }
}
