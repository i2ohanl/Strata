//
//  View+DialogFieldFocus.swift
//  Strata
//

import SwiftUI

extension View {
    /// A form field is plain text until it has focus. The box is drawn around it, so nothing moves.
    func dialogFieldFocus(_ isFocused: Bool) -> some View {
        background {
            if isFocused {
                RoundedRectangle(cornerRadius: 7)
                    .fill(.focusedFieldFill)
                    .strokeBorder(.tint, lineWidth: 1.5)
                    .padding(.horizontal, -5.5)
                    .padding(.vertical, -4)
            }
        }
    }
}
