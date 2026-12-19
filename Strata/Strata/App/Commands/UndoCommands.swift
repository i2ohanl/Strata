//
//  UndoCommands.swift
//  Strata
//

import SwiftUI

/// Replaces the system's Undo and Redo, which would undo one text field's typing alone.
/// With no page taking them (a dialog is open), they fall through to the system's.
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
