//
//  StreakMarkRecord.swift
//  Strata
//

import Foundation
import GRDB

nonisolated struct StreakMarkRecord: Codable, Sendable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "streak_marks"

    var streakID: String
    var date: CalendarDate
    var x: Double
    var y: Double
    var updatedAt: Int64

    enum CodingKeys: String, CodingKey {
        case streakID = "streak_id"
        case date
        case x
        case y
        case updatedAt = "updated_at"
    }

    init(streakID: UUID, date: CalendarDate, place: StreakBadgePlace) {
        self.streakID = streakID.uuidString
        self.date = date
        x = place.x
        y = place.y
        updatedAt = BlockRecord.epochMilliseconds(Date())
    }

    var place: StreakBadgePlace { StreakBadgePlace(x: x, y: y) }
}
