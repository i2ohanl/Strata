//
//  DialogColorField.swift
//  Strata
//

import SwiftUI

/// `name` and `shown` can differ from `selection` where the colour is inherited, not chosen.
struct DialogColorField<Stop: Hashable>: View {
    let name: String
    let shown: Color
    var isInherited = false
    /// Off while `shown` isn't in the palette.
    var marksSelection = true
    @Binding var selection: ColorPalette
    let stop: Stop
    let focus: FocusState<Stop?>.Binding
    @Binding var isOpen: Bool

    var body: some View {
        DialogFormField(label: "Colour") {
            Button { isOpen = true } label: {
                DialogMenuValue(text: name, dotColor: shown, isQuiet: isInherited)
            }
            .buttonStyle(.plain)
            .focusable(false)
            .accessibilityLabel("Colour")
            .accessibilityValue(name)
            .dialogFieldFocus(focus.wrappedValue == stop || isOpen)
            .dialogKeyStop(stop, focus: focus, keys: [.space, .downArrow, .upArrow]) { _ in isOpen = true }
            // Outside the key stop, which would otherwise take the pop-out's arrows and Space.
            .popover(isPresented: $isOpen, arrowEdge: .bottom) {
                PalettePicker(selection: $selection, takesKeyboard: true,
                              marksSelection: marksSelection) { isOpen = false }
            }
        }
    }
}
