//
//  View+DialogField.swift
//  Strata
//

import SwiftUI

extension View {
    /// A text field drawn by us, not the system: `.plain` renders no chrome,
    /// so there is no system focus ring. Focus is shown by the 1pt border
    /// taking the accent colour — no glow, no animation.
    func dialogField(focused: Bool) -> some View {
        self
            .textFieldStyle(.plain)
            .fieldBox(focused: focused)
            // `.plain` also loses the system I-beam over the padded box, so
            // set it ourselves for the whole drawn field, not just the text.
            .onHover { hovering in
                if hovering { NSCursor.iBeam.push() } else { NSCursor.pop() }
            }
    }

    /// The box a dialog field is drawn in: a tinted, rounded rectangle with
    /// a 1pt border. Also what a menu or date button wears, so it sits
    /// among the text fields as one of them.
    func fieldBox(focused: Bool = false) -> some View {
        self
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(focused ? AnyShapeStyle(.tint) : AnyShapeStyle(.gray.opacity(0.45))))
    }
}
