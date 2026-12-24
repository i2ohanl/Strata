//
//  ProjectStore+AreaTarget.swift
//  Strata
//

import Foundation
import GRDB

extension ProjectStore {
    /// `prepare` writes what the area needs inside the caller's transaction; `adopt` follows once it has committed.
    struct AreaTarget {
        let id: UUID
        var newArea: Block?
    }

    /// A blank new name is refused; the menus never offer one.
    func resolveArea(_ choice: AreaChoice) throws -> AreaTarget {
        switch choice {
        case let .existing(id):
            return AreaTarget(id: id)
        case let .new(title):
            guard let title = title.trimmedOrNil else { throw ProjectStoreError.areaNeedsName }
            let area = Block(ownerID: ownerID, payload: .area(AreaContent(title: title)), updatedAt: .nowForStorage)
            return AreaTarget(id: area.id, newArea: area)
        }
    }

    /// Inserts a new area at the end of the user's, or opens a collapsed one, and those around it,
    /// so the project shows where it landed.
    func prepare(_ target: AreaTarget, _ db: Database) throws {
        if let newArea = target.newArea {
            try BlockRecord(newArea).insert(db)
            try db.setSettingIDs(Self.areaOrderKey, topLevelAreaIDs + [target.id])
        } else {
            try storeOpened(areaAndAncestorIDs(of: target.id), db)
        }
    }

    func adopt(_ target: AreaTarget) {
        if let newArea = target.newArea { areas.insert(newArea, at: max(areas.count - 1, 0)) }
        collapsedAreaIDs.subtract(areaAndAncestorIDs(of: target.id))
    }
}
