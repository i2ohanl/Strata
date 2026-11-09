//
//  ClockTimeField.swift
//  Strata
//

import SwiftUI

/// Read on leaving the field or Return; text that is not a time goes back to the last good one.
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
            // Typing doesn't touch `time` until committed, so a change seen here is this field's own commit
            // or one from elsewhere (the start moving the end), and shows at once.
            .onChange(of: time) { _, new in
                text = new?.description ?? ""
            }
            .onChange(of: isFocused) { _, focused in
                if !focused { commit() }
            }
    }

    private func commit() {
        if let typed = ClockTime(typed: text) {
            time = typed
        } else if isOptional && text.trimmingCharacters(in: .whitespaces).isEmpty {
            time = nil
        }
        text = time?.description ?? ""
    }
}
