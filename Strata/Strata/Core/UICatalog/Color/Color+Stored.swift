//
//  Color+Stored.swift
//  Strata
//

import SwiftUI

extension Color {
    init(stored hex: String?) {
        guard let hex else { self = .neutralDefault; return }
        self = ColorPalette(hex: hex).map { Color($0.assetName) } ?? Color(hex: hex) ?? .neutralDefault
    }

    static let neutralDefault: Color = .gray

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
