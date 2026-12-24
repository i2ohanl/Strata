//
//  StreakColor.swift
//  Strata
//

import Foundation

nonisolated struct StreakColor: Hashable, Sendable {
    let name: String
    let badge: String
    let count: String

    /// A name no longer in the catalogue keeps its streak, in grey.
    static func named(_ name: String) -> StreakColor {
        StreakCatalog.colors.first { $0.name == name } ?? StreakColor(name: name, badge: "#808080", count: "#bfbfbf")
    }
}
