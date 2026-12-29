//
//  DialogFooter.swift
//  Strata
//

import SwiftUI

struct DialogFooter<Stop: Hashable>: View {
    let confirmTitle: String
    /// Only dims the button: confirming still runs, so the form can point at what is missing.
    let canConfirm: Bool
    /// Return, unless the focused field takes Return itself.
    var confirmShortcut = KeyboardShortcut.defaultAction
    /// Off while Escape means something else, such as closing a field.
    var cancelsOnEscape = true
    let cancelStop: Stop
    let confirmStop: Stop
    let focus: FocusState<Stop?>.Binding
    var onCancel: () -> Void
    var onConfirm: () -> Void
    /// With a stop, there is a Delete button at the left.
    var deleteStop: Stop?
    var onDelete: () -> Void = {}

    var body: some View {
        HStack(spacing: 6) {
            if let deleteStop {
                Button("Delete", action: onDelete)
                    .buttonStyle(DialogButtonStyle(role: .delete))
                    .focusable(false)
                    .dialogFocusRing(focus.wrappedValue == deleteStop)
                    .dialogKeyStop(deleteStop, focus: focus, keys: [.space, .return]) { _ in onDelete() }
                    // Lines its text up with the fields above.
                    .padding(.leading, -DialogButtonStyle.quietInset)
            }
            Spacer(minLength: 0)
            Button("Cancel", action: onCancel)
                .keyboardShortcut(cancelsOnEscape ? .cancelAction : nil)
                .buttonStyle(DialogButtonStyle(role: .cancel))
                .focusable(false)
                .dialogFocusRing(focus.wrappedValue == cancelStop)
                .dialogKeyStop(cancelStop, focus: focus, keys: [.space, .return]) { _ in onCancel() }
            Button(confirmTitle, action: onConfirm)
                .keyboardShortcut(takesReturnItself ? nil : confirmShortcut)
                .buttonStyle(DialogButtonStyle(role: .confirm, isDimmed: !canConfirm))
                .focusable(false)
                .dialogFocusRing(focus.wrappedValue == confirmStop)
                .dialogKeyStop(confirmStop, focus: focus, keys: [.space]) { _ in onConfirm() }
        }
    }
    private var takesReturnItself: Bool {
        guard let focused = focus.wrappedValue else { return false }
        return focused == cancelStop || focused == deleteStop
    }
}
