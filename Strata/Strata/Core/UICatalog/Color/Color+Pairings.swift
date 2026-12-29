//
//  Color+Pairings.swift
//  Strata
//

import SwiftUI

// Tier three of the colour system (CODING_STANDARDS.md): a tier-one colour plus a strength, named for the job it does.
extension ShapeStyle where Self == Color {
    // MARK: Layers above the content

    static var scrim: Color { Color.shadeDark.opacity(.medium) }

    static var dropShadow: Color { Color.shadeDark.opacity(.soft) }

    // MARK: Edges and panels

    static var outline: Color { Color.shadeDark.opacity(.subtle) }

    static var fieldBorder: Color { Color.shadeNeutral.opacity(.medium) }

    /// The hairlines between days of the month grid.
    static var gridLine: Color { Color.shadeLight.opacity(.subtle) }

    /// The hours behind a new item in its dialog, quieter than the month's lines.
    static var timelineRule: Color { Color.shadeLight.opacity(.faint) }

    static var insetPanel: Color { Color.shadeDark.opacity(.faint) }

    /// Hatching over the part of a day box that has passed.
    static var elapsedHatch: Color { Color.shadeLight.opacity(.subtle) }

    /// The column beside a create dialog's form.
    static var sideColumn: Color { Color.shadeDark.opacity(.subtle) }

    /// Along the bottom of a dialog while it asks before deleting.
    static var dangerPanel: Color { Color.danger.opacity(.subtle) }

    /// The groove a dialog's tabs sit in.
    static var tabTrack: Color { Color.shadeDark.opacity(.soft) }

    // MARK: Interaction

    static var selectedTab: Color { Color.shadeLight.opacity(.subtle) }

    static var hoverHighlight: Color { Color.shadeLight.opacity(.subtle) }

    /// A hovered sidebar row, quieter than a hovered button.
    static var rowHoverHighlight: Color { Color.shadeLight.opacity(.trace) }

    /// The key behind a shortcut, such as ⌘1 in a dialog's tabs.
    static var keyCap: Color { Color.shadeLight.opacity(.subtle) }

    static var helpMark: Color { Color.shadeLight.opacity(.subtle) }

    static var pressShade: Color { Color.shadeDark.opacity(.subtle) }

    // MARK: Text on a fill

    static var onLightFill: Color { Color.shadeDark.opacity(.strong) }
}

extension ShapeStyle where Self == AnyShapeStyle {
    static var fieldFill: AnyShapeStyle { AnyShapeStyle(.quaternary.opacity(.medium)) }

    static var focusedFieldFill: AnyShapeStyle { AnyShapeStyle(.tint.opacity(.soft)) }
}
