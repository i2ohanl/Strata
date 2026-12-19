//
//  AreaMenuEntry.swift
//  Strata
//

import Foundation

/// An area as an Area menu lists it, indented under the area holding it.
nonisolated struct AreaMenuEntry: Identifiable, Equatable {
    let id: UUID
    let title: String

    /// Menu items ignore padding, so the indent is made of spaces that don't collapse.
    private static let indent = "\u{2003}"

    /// `areas` is in sidebar order, so an area always comes before its sub-areas.
    static func entries(for areas: [Block]) -> [AreaMenuEntry] {
        var depths: [UUID: Int] = [:]
        return areas.map { area in
            let depth = area.parentID.flatMap { depths[$0] }.map { $0 + 1 } ?? 0
            depths[area.id] = depth
            return AreaMenuEntry(
                id: area.id,
                title: String(repeating: indent, count: depth) + (area.areaTitle ?? ""))
        }
    }
}
