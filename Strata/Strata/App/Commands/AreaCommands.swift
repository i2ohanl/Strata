//
//  AreaCommands.swift
//  Strata
//

import SwiftUI

struct AreaCommands: Commands {
    @FocusedValue(\.areaActions) private var actions

    var body: some Commands {
        CommandGroup(before: .sidebar) {
            // "=" is the key "+" is on: a shortcut bound to "+" would need Shift as well.
            Button("Open Area") { actions?.open?() }
                .keyboardShortcut("=", modifiers: .command)
                .disabled(actions?.open == nil)
            Button("Close Area") { actions?.close?() }
                .keyboardShortcut("-", modifiers: .command)
                .disabled(actions?.close == nil)
            Button("Open All Areas") { actions?.openAll?() }
                .keyboardShortcut("=", modifiers: [.command, .shift])
                .disabled(actions?.openAll == nil)
            Button("Close All Areas") { actions?.closeAll?() }
                .keyboardShortcut("-", modifiers: [.command, .shift])
                .disabled(actions?.closeAll == nil)
        }
    }
}
