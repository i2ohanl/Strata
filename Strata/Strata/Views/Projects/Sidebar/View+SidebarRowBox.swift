//
//  View+SidebarRowBox.swift
//  Strata
//

import SwiftUI

extension View {
    /// The rounded box behind a sidebar row: faint on hover, bordered while the keyboard is on it.
    func sidebarRowBox(isHovered: Bool, isHighlighted: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 6)
        return padding(.vertical, 4)
            .padding(.horizontal, 6)
            .background(isHovered ? Color.rowHoverHighlight : .clear, in: shape)
            .overlay { if isHighlighted { shape.strokeBorder(.tint, lineWidth: 1.5) } }
            .padding(.horizontal, -6)
            .padding(.vertical, -4)
    }
}
