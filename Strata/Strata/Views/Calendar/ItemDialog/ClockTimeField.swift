//
//  ClockTimeField.swift
//  Strata
//

import SwiftUI

/// A 24-hour time typed into a field: "17:00". What's typed is read when
/// the field is left or Return is pressed; text that isn't a time goes back
/// to the last good one. An optional field may also be cleared, which sets
/// `nil`.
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
            // Typing doesn't touch `time` until it is committed, so a change
            // seen here is either this field's own commit or one from
            // elsewhere (the start moving the end) — and it shows at once,
            // even if focus has already moved into this field.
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
