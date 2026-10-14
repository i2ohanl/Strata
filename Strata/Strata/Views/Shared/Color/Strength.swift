//
//  Strength.swift
//  Strata
//

import SwiftUI

/// How strongly something shows, named for the effect and not the number.
/// This is the second tier of the interface colour system: tier one is the
/// colours (`Color+Base.swift`), tier three is the named pairings of a colour
/// with a strength (`Color+Pairings.swift`).
///
/// How to use it:
/// - Say `.opacity(.soft)`, never `.opacity(0.25)`. A bare number in a view is
///   a value this scale can't see.
/// - The scale is deliberately short. If a value falls between two levels,
///   pick the nearer one rather than adding a level; add one only when
///   something really can't live on this scale.
/// - It applies to any colour, including a project's, which has no fixed
///   pairing to name (`color.opacity(.soft)`).
/// - The levels are ordered, so a lower one is always quieter than a higher
///   one. Keep them that way if you retune them.
enum Strength: Double {
    /// Barely there: a recessed panel, one step off its surroundings.
    case faint = 0.08
    /// A hairline, or a flat tint over a control as it is hovered or pressed.
    case subtle = 0.15
    /// Visible but secondary: a shadow, a selection tint.
    case soft = 0.25
    /// Half-way: a dimming layer, a border, a field's fill, a disabled control.
    case medium = 0.5
    /// Clearly present, a little held back: a control at rest that brightens
    /// when the pointer arrives.
    case firm = 0.65
    /// Nearly solid, still letting a little through: softened text, a
    /// dragged ghost.
    case strong = 0.8
}

extension Color {
    /// This colour at a named strength; `nil` leaves it fully opaque, which
    /// is what the unchanged side of a conditional wants
    /// (`color.opacity(isHovered ? nil : .firm)`).
    func opacity(_ strength: Strength?) -> Color {
        opacity(strength?.rawValue ?? 1)
    }
}

extension View {
    /// This view at a named strength; `nil` leaves it fully shown
    /// (`.opacity(isDisabled ? .medium : nil)`).
    func opacity(_ strength: Strength?) -> some View {
        opacity(strength?.rawValue ?? 1)
    }
}

extension ShapeStyle {
    /// This style at a named strength. A `Color` uses its own overload above
    /// and keeps its type. (No `nil` here: a style with no strength is just
    /// the style.)
    func opacity(_ strength: Strength) -> some ShapeStyle {
        opacity(strength.rawValue)
    }
}
