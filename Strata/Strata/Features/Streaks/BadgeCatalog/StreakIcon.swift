//
//  StreakIcon.swift
//  Strata
//

import Foundation

nonisolated struct StreakIcon: Hashable, Sendable {
    let name: String
    let symbolName: String

    /// A name no longer in the catalogue keeps its streak, with a stand-in symbol.
    static func named(_ name: String) -> StreakIcon {
        StreakCatalog.icons.first { $0.name == name } ?? StreakIcon(name: name, symbolName: "questionmark")
    }
}
