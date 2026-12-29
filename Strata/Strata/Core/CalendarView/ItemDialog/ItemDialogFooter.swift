//
//  ItemDialogFooter.swift
//  Strata
//

import SwiftUI

/// Cancel and Create, or Delete, Cancel and Save for an item being edited.
struct ItemDialogFooter: View {
    let typeName: String
    let save: ItemDialogSave
    var onCancel: () -> Void
    var onDelete: () -> Void = {}

    var body: some View {
        DialogFooter(confirmTitle: save.isEditing ? "Save" : "Create \(typeName)",
                     canConfirm: save.isReady,
                     // In the notes, Return adds a line.
                     confirmShortcut: save.focus.wrappedValue == .notes
                         ? KeyboardShortcut(.return, modifiers: .command) : .defaultAction,
                     cancelStop: .cancel, confirmStop: .confirm, focus: save.focus,
                     onCancel: onCancel, onConfirm: save.run,
                     deleteStop: save.isEditing ? .delete : nil, onDelete: onDelete)
    }
}
