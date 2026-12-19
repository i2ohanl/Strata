//
//  NewItemCommands.swift
//  Strata
//

import SwiftUI

/// Takes Cmd-N from the system's New Window.
struct NewItemCommands: Commands {
    @FocusedValue(\.newItem) private var newItem
    @FocusedValue(\.newProjectOrArea) private var newProjectOrArea

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Item…") { newItem?() }
                .keyboardShortcut("n", modifiers: .command)
                .disabled(newItem == nil)
            Button("New Project or Area…") { newProjectOrArea?() }
                .keyboardShortcut("n", modifiers: [.command, .shift])
                .disabled(newProjectOrArea == nil)
        }
    }
}
