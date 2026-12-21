//
//  Color+Streaks.swift
//  Strata
//

import SwiftUI

// Streak notification colors
extension ShapeStyle where Self == Color {
    static var streakDue: Color { .orange }
    static var streakTick: Color { .white }
}

// Streak card and popup colors
extension ShapeStyle where Self == Color {
    static var streakCard: Color { Color.shadeLight.opacity(.faint) }
    static var streakReelTrack: Color { Color.shadeDark.opacity(.soft) }
}
