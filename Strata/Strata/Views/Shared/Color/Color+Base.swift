//
//  Color+Base.swift
//  Strata
//

import SwiftUI

// Tier one of the colour system (CLAUDE.md): opaque colours named for what they represent, never with opacity.
extension ShapeStyle where Self == Color {
    // MARK: Status

    static var danger: Color { .red }

    /// A destructive control that sits quietly until it's needed.
    static var quietDanger: Color { Color(red: 0.72, green: 0.26, blue: 0.24) }

    // MARK: Marks

    static var todayMarker: Color { .red }

    static var draftBorder: Color { .white }

    // MARK: Text on a fill

    static var onDarkFill: Color { .white }

    // MARK: Shades — bases for tier three, not for use bare

    static var shadeDark: Color { .black }

    static var shadeLight: Color { .white }

    static var shadeNeutral: Color { .gray }
}
