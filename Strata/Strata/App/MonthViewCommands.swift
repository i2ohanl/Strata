//
//  MonthViewCommands.swift
//  Strata
//

import SwiftUI

struct MonthViewCommands: Commands {
    @FocusedValue(\.monthViewStyle) private var style

    var body: some Commands {
        CommandGroup(before: .sidebar) {
            Button(style?.wrappedValue == .fill ? "Show Pills" : "Show Colours") {
                style?.wrappedValue.toggle()
            }
            .keyboardShortcut("t", modifiers: .command)
            .disabled(style == nil)
        }
    }
}
