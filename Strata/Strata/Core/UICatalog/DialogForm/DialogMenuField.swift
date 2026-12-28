//
//  DialogMenuField.swift
//  Strata
//

import SwiftUI

/// A field that opens a menu of choices. SwiftUI's own `Menu` can't be opened by a key press.
struct DialogMenuField<Stop: Hashable>: View {
    let label: String
    let value: String
    let items: [PopUpMenu.Item]
    let stop: Stop
    let focus: FocusState<Stop?>.Binding
    @Binding var isOpen: Bool

    var body: some View {
        DialogFormField(label: label) {
            Button { isOpen = true } label: {
                DialogMenuValue(text: value)
            }
            .buttonStyle(.plain)
            .focusable(false)
            .accessibilityLabel(label)
            .accessibilityValue(value)
            .background(PopUpMenu(items: items, isOpen: $isOpen))
            .dialogFieldFocus(focus.wrappedValue == stop || isOpen)
            .dialogKeyStop(stop, focus: focus, keys: [.space, .downArrow, .upArrow]) { _ in isOpen = true }
        }
    }
}
