//
//  StreakRecord.swift
//  Strata
//

import Foundation
import GRDB

nonisolated struct StreakRecord: Codable, Sendable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "streaks"

    var id: String
    var ownerID: String
    var name: String
    var icon: String
    var color: String
    var targets: StreakTarget
    var position: Int
    var updatedAt: Int64

    enum CodingKeys: String, CodingKey {
        case id
        case ownerID = "owner_id"
        case name
        case icon
        case color
        case targets
        case position
        case updatedAt = "updated_at"
    }

    init(_ streak: Streak) {
        id = streak.id.uuidString
        ownerID = streak.ownerID.uuidString
        name = streak.name
        icon = streak.icon.name
        color = streak.color.name
        targets = streak.target
        position = streak.position
        updatedAt = BlockRecord.epochMilliseconds(streak.updatedAt)
    }

    func streak() throws -> Streak {
        guard let id = UUID(uuidString: id), let ownerID = UUID(uuidString: ownerID) else {
            throw BlockRecordError.malformedUUID(id)
        }
        return Streak(
            id: id, ownerID: ownerID, name: name, icon: .named(icon), color: .named(color),
            target: targets, position: position, updatedAt: Date(timeIntervalSince1970: Double(updatedAt) / 1000))
    }
}
