//
//  Color+Stored.swift
//  CalendarApp
//

import SwiftUI

extension Color {
    /// §4's colour derivation for a project. A project has no project above
    /// it, so the walk is two steps: its own colour, else the neutral default.
    ///
    /// A stored value that is one of the seven swatches resolves through the
    /// asset catalog; any other well-formed hex still renders as itself.
    static func project(stored hex: String?) -> Color {
        guard let hex else { return neutralDefault }
        if let swatch = ProjectPalette(hex: hex) { return Color(swatch.assetName) }
        return Color(hex: hex) ?? neutralDefault
    }

    /// The colour of a block that has none of its own and no project to
    /// borrow from.
    static let neutralDefault: Color = .gray

    /// Parses `#rrggbb`. Anything else is `nil` rather than a guess.
    init?(hex: String) {
        var digits = Substring(hex)
        if digits.hasPrefix("#") { digits = digits.dropFirst() }
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return nil }

        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255)
    }
}
