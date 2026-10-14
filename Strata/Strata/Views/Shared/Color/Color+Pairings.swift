//
//  Color+Pairings.swift
//  Strata
//

import SwiftUI

// Tier three of the interface colour system: the named pairings of a colour
// (`Color+Base.swift`) with a strength (`Strength.swift`), for the interface
// around the content — dialogs, fields, buttons.
//
// How to use it:
// - Each entry is a colour plus a strength and nothing else. Keep it that
//   way: a pairing is written here once, so a view never has to know
//   which colour or how strong.
// - Name an entry for the job it does (`.scrim`), not for how it looks.
//   Comment what it represents and where it is used.
// - Only a pairing that is fixed and shared belongs here. A strength on a
//   colour that varies — a project's, say — is `color.opacity(.soft)` in the
//   view, with no entry.
// - Don't tune an entry's strength for one view (`.scrim.opacity(0.6)`). If a
//   view really needs different, that is a second entry.
extension ShapeStyle where Self == Color {

    // MARK: Layers above the content

    /// The dimming layer behind a modal dialog. Also swallows clicks, so
    /// nothing beneath it is reachable.
    static var scrim: Color { Color.shadeDark.opacity(.medium) }

    /// The shadow of something lifted off the page: a dialog, or a block
    /// being dragged.
    static var dropShadow: Color { Color.shadeDark.opacity(.soft) }

    // MARK: Edges and panels

    /// A hairline around a colour swatch, so a pale swatch still has an edge
    /// against the dialog behind it. Also the border of a bordered button.
    static var outline: Color { Color.shadeDark.opacity(.subtle) }

    /// The border of a form field, a field-like menu, or the item-type bar,
    /// while it is not focused. A focused field uses the tint instead.
    static var fieldBorder: Color { Color.shadeNeutral.opacity(.medium) }

    /// A recessed panel set into a dialog, one step darker than the dialog
    /// itself: the calendar preview strip.
    static var insetPanel: Color { Color.shadeDark.opacity(.faint) }

    // MARK: Interaction

    /// A flat lightening laid over a control while the pointer is on it.
    static var hoverHighlight: Color { Color.shadeLight.opacity(.subtle) }

    /// A flat darkening laid over a control while it is pressed.
    static var pressShade: Color { Color.shadeDark.opacity(.subtle) }

    // MARK: Text on a fill

    /// Text on a light fill, such as the pastel project swatches: near-black
    /// rather than pure black so it doesn't glare. Pair with `onDarkFill`.
    static var onLightFill: Color { Color.shadeDark.opacity(.strong) }
}

extension ShapeStyle where Self == AnyShapeStyle {
    /// The fill of a form field, a field-like menu, the item-type bar, and
    /// the base of a plain button: the system's quaternary fill, at half.
    static var fieldFill: AnyShapeStyle { AnyShapeStyle(.quaternary.opacity(.medium)) }
}
