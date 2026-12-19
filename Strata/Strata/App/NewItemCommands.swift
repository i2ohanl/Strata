//
//  NewItemCommands.swift
//  Strata
//

import SwiftUI

/// Takes Cmd-N from the system's New Window.
struct NewItemCommands: Commands {
    @FocusedValue(\.newItem) private var newItem

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Item…") { newItem?() }
                .keyboardShortcut("n", modifiers: .command)
                .disabled(newItem == nil)
        }
    }
}
