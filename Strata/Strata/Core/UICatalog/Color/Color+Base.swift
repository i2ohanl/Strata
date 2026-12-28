//
//  Color+Base.swift
//  Strata
//

import SwiftUI

// Tier one of the colour system (CODING_STANDARDS.md): opaque colours named for what they represent, never with opacity.
extension ShapeStyle where Self == Color {
    // MARK: Status

    static var danger: Color { .red }

    /// A destructive control that sits quietly until it's needed.
    static var quietDanger: Color { Color(red: 0.72, green: 0.26, blue: 0.24) }

    // MARK: Marks

    /// Behind today's day number in the month view.
    static var todayChip: Color { Color(white: 0.85) }
    static var draftBorder: Color { .white }

    /// The current time on a chart that mixes several projects' colours.
    static var nowLine: Color { .white }

    /// The month colour view's count of a day's items it can't draw.
    static var hiddenItemsBadge: Color { Color(white: 0.4) }

    /// An area's calendar checkbox; areas have no colour of their own.
    static var areaCheckbox: Color { Color(white: 0.65) }

    // MARK: Create dialogs

    /// A new area's band, a grey outside the palette so it can't be taken for a chosen colour.
    static var areaBand: Color { Color(red: 0.361, green: 0.361, blue: 0.38) }

    static var confirmButton: Color { Color(white: 0.95) }

    static var confirmButtonDisabled: Color { Color(white: 0.29) }

    // MARK: Surfaces

    /// The window's own background, for a tinted fill that must hide what's behind it.
    static var windowSurface: Color { Color(nsColor: .windowBackgroundColor) }

    // MARK: Text on a fill

    static var onDarkFill: Color { .white }

    // MARK: Shades — bases for tier three, not for use bare

    static var shadeDark: Color { .black }

    static var shadeLight: Color { .white }

    static var shadeNeutral: Color { .gray }
}
