//
//  View+DialogField.swift
//  Strata
//

import SwiftUI

extension View {
    func dialogField(focused: Bool) -> some View {
        self
            .textFieldStyle(.plain)
            .fieldBox(focused: focused)
            // `.plain` loses the system I-beam over the padded box, so set it for the whole drawn field.
            .onHover { hovering in
                if hovering { NSCursor.iBeam.push() } else { NSCursor.pop() }
            }
    }

    func fieldBox(focused: Bool = false) -> some View {
        self
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .background(.fieldFill, in: RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(focused ? AnyShapeStyle(.tint) : AnyShapeStyle(.fieldBorder)))
    }
}
