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

/// Saves the draft, or goes to the field to fix.
/// It reads the draft live: Return can run an action kept from an earlier update, with that update's values.
struct ItemDialogSave {
    @Binding var draft: CalendarItemDraft
    let clashingCloud: () -> Block?
    var isEditing = false
    let focus: FocusState<ItemDialogFocus?>.Binding
    @Binding var error: String?
    let onSave: (_ payload: BlockPayload, _ projectID: UUID) throws -> Void

    var isReady: Bool { draft.isValid && clashingCloud() == nil }

    func run() {
        if let problem = ItemDialogFocus.firstProblem(in: draft, clashingWith: clashingCloud()) {
            focus.wrappedValue = problem
            return
        }
        guard let payload = draft.payload() else { return }
        do {
            try onSave(payload, draft.projectID)
        } catch {
            self.error = draft.failureMessage(error, verb: isEditing ? "save" : "create")
            DialogCaret.moveToEndAfterReturn()
        }
    }
}
