//
//  View+ErrorAlert.swift
//  Strata
//

import SwiftUI

extension View {
    /// Shown while `message` is set; dismissing it clears `message`.
    func errorAlert(_ title: String, message: Binding<String?>) -> some View {
        alert(title, isPresented: Binding(get: { message.wrappedValue != nil },
                                          set: { if !$0 { message.wrappedValue = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }
}
