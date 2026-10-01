//
//  UndoCommands.swift
//  Strata
//

import SwiftUI

/// Edit ▸ Undo and Redo, in place of the system's. The system's would go to
/// whichever text field has focus and undo its typing alone; these go to the
/// open project page, whose undo covers every edit in order — typing
/// included — so there is one history, not one per field.
///
/// With no page taking them (a dialog is open, say), they hand the key to
/// the system as before, so the dialog's own fields still undo.
struct UndoCommands: Commands {
    @FocusedValue(\.pageUndo) private var pageUndo

    var body: some Commands {
        CommandGroup(replacing: .undoRedo) {
            Button("Undo") {
                if let pageUndo {
                    pageUndo.undo()
                } else {
                    NSApp.sendAction(Selector(("undo:")), to: nil, from: nil)
                }
            }
            .keyboardShortcut("z", modifiers: .command)
            .disabled(pageUndo.map { !$0.canUndo } ?? false)

            Button("Redo") {
                if let pageUndo {
                    pageUndo.redo()
                } else {
                    NSApp.sendAction(Selector(("redo:")), to: nil, from: nil)
                }
            }
            .keyboardShortcut("z", modifiers: [.command, .shift])
            .disabled(pageUndo.map { !$0.canRedo } ?? false)
        }
    }
}
