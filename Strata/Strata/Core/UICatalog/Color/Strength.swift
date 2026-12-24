//
//  Strength.swift
//  Strata
//

import SwiftUI

/// Tier two of the colour system (CODING_STANDARDS.md): named opacity levels, ordered quiet to loud.
enum Strength: Double {
    case trace = 0.04
    case faint = 0.08
    case subtle = 0.15
    case soft = 0.25
    case medium = 0.5
    case firm = 0.65
    case strong = 0.8
}

extension Color {
    /// `nil` leaves it fully opaque, for the unchanged side of a conditional.
    func opacity(_ strength: Strength?) -> Color {
        opacity(strength?.rawValue ?? 1)
    }
}

extension View {
    /// `nil` leaves it fully shown, for the unchanged side of a conditional.
    func opacity(_ strength: Strength?) -> some View {
        opacity(strength?.rawValue ?? 1)
    }
}

extension ShapeStyle {
    func opacity(_ strength: Strength) -> some ShapeStyle {
        opacity(strength.rawValue)
    }
}
