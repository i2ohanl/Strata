//
//  ClockTimeField.swift
//  Strata
//

import SwiftUI

/// Read as it is typed, so a time still being edited is never lost on Create; tidied on leaving the field or Return.
struct ClockTimeField: View {
    @Binding var time: ClockTime?
    var placeholder = "--:--"
    var isOptional = false

    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(placeholder, text: $text)
            .focused($isFocused)
            .onSubmit(commit)
            .dialogField(focused: isFocused)
            .frame(width: 72)
            .onAppear { text = time?.description ?? "" }
            .onChange(of: text) {
                if isFocused { readTime() }
            }
            // Text that already reads as this time is left alone, so typing isn't rewritten mid-word.
            .onChange(of: time) { _, new in
                if !isFocused || ClockTime(typed: text) != new { text = new?.description ?? "" }
            }
            .onChange(of: isFocused) { _, focused in
                if !focused { commit() }
            }
    }

    private func commit() {
        readTime()
        text = time?.description ?? ""
    }

    private func readTime() {
        if let typed = ClockTime(typed: text) {
            time = typed
        } else if isOptional && text.trimmingCharacters(in: .whitespaces).isEmpty {
            time = nil
        }
    }
}
