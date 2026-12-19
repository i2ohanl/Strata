//
//  ProjectStore+SidebarOrder.swift
//  Strata
//

import Foundation

extension ProjectStore {
    /// Every area is followed by its sub-areas. The top level is in stored order, with Other projects last;
    /// an area its stored order or its parent's `children` misses (written elsewhere) follows in rowid order.
    static func sidebarOrder(_ areas: [Block], stored: [UUID], defaultAreaID: UUID) -> [Block] {
        let siblings = Dictionary(grouping: areas.filter { $0.id != defaultAreaID }, by: \.parentID)

        func branches(under parentID: UUID?, order: [UUID]) -> [Block] {
            let unordered = siblings[parentID] ?? []
            let byID = Dictionary(uniqueKeysWithValues: unordered.map { ($0.id, $0) })
            let ordered = order.compactMap { byID[$0] } + unordered.filter { !order.contains($0.id) }
            return ordered.flatMap { [$0] + branches(under: $0.id, order: $0.children) }
        }
        return branches(under: nil, order: stored) + areas.filter { $0.id == defaultAreaID }
    }

    /// An area's sub-areas come before its own projects. `areas` is already in sidebar order.
    static func projectsInAreaOrder(_ projects: [Block], areas: [Block]) -> [Block] {
        let byID = Dictionary(uniqueKeysWithValues: projects.map { ($0.id, $0) })
        let siblings = Dictionary(grouping: areas, by: \.parentID)

        func placed(under parentID: UUID?) -> [Block] {
            (siblings[parentID] ?? []).flatMap { area in
                placed(under: area.id) + area.children.compactMap { byID[$0] }
            }
        }
        let placed = placed(under: nil)
        let placedIDs = Set(placed.map(\.id))
        return placed + projects.filter { !placedIDs.contains($0.id) }
    }

    func sortForSidebar(topLevel: [UUID]) {
        areas = Self.sidebarOrder(areas, stored: topLevel, defaultAreaID: defaultAreaID)
        projects = Self.projectsInAreaOrder(projects, areas: areas)
    }

    /// The user's, so without Other projects.
    var topLevelAreaIDs: [UUID] {
        areas.filter { $0.parentID == nil && $0.id != defaultAreaID }.map(\.id)
    }
}
