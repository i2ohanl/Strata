//
//  AreaNameField.swift
//  Strata
//

import SwiftUI

/// Return, leaving the field or leaving its page saves; Escape cancels. Only the first of these counts.
struct AreaNameField: View {
    let initialName: String
    var onSave: (String) -> Void
    var onCancel: () -> Void

    @State private var name = ""
    @FocusState private var isFocused: Bool
    @State private var isFinished = false

    var body: some View {
        TextField("Area name", text: $name)
            .textFieldStyle(.plain)
            .focused($isFocused)
            .onSubmit { finish { onSave(name) } }
            // Escape ends editing before `onExitCommand` runs, and ending editing saves; catch the key first.
            .onKeyPress(.escape) {
                finish(onCancel)
                return .handled
            }
            .onChange(of: isFocused) { _, focused in
                if !focused { finish { onSave(name) } }
            }
            // Leaving the page removes the field before it hears that it lost focus.
            .onDisappear { finish { onSave(name) } }
            // The list can reuse this view, so each appearance starts afresh. Focus waits a run-loop turn:
            // a closing menu hands focus back to the list after this view appears.
            .onAppear {
                name = initialName
                isFinished = false
                DispatchQueue.main.async { isFocused = true }
            }
    }

    private func finish(_ action: () -> Void) {
        guard !isFinished else { return }
        isFinished = true
        action()
    }
}
