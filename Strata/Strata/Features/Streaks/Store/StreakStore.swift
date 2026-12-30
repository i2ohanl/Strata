//
//  StreakStore.swift
//  Strata
//

import Foundation
import GRDB
import Observation

@Observable
final class StreakStore {
    typealias Marks = [CalendarDate: StreakBadgePlace]

    static let limit = 4

    private let database: AppDatabase
    private let ownerID: UUID

    /// In the card's order.
    private(set) var streaks: [Streak] = []
    private(set) var marks: [Streak.ID: Marks] = [:]
    private(set) var cardSize = StreakCardSize.grid
    private(set) var showsBadgesOnCalendar = true

    var canCreate: Bool { streaks.count < Self.limit }

    init(database: AppDatabase) throws {
        self.database = database
        ownerID = try database.ownerID()
    }

    func load() throws {
        let (streaks, records, size, hidden) = try database.dbQueue.read { db in
            (try StreakRecord.fetchAll(db, sql: "SELECT * FROM streaks ORDER BY position").map { try $0.streak() },
             try StreakMarkRecord.fetchAll(db),
             try db.setting(Self.cardSizeKey),
             try db.setting(Self.badgesHiddenKey))
        }
        self.streaks = streaks
        cardSize = size.flatMap(StreakCardSize.init(rawValue:)) ?? .grid
        showsBadgesOnCalendar = hidden != "true"
        marks = Dictionary(uniqueKeysWithValues: streaks.map { streak in
            let own = records.filter { $0.streakID == streak.id.uuidString }
            return (streak.id, Dictionary(uniqueKeysWithValues: own.map { ($0.date, $0.place) }))
        })
    }

    func progress(of streak: Streak, today: CalendarDate) -> StreakProgress {
        StreakProgress(markedDays: Set(marks[streak.id, default: [:]].keys), target: streak.target, today: today)
    }

    // MARK: - Card

    var cardFocusOrder: StreakCardFocusOrder {
        StreakCardFocusOrder(streakIDs: streaks.map(\.id), size: cardSize)
    }

    func setCardSize(_ size: StreakCardSize) throws {
        try database.dbQueue.write { db in try db.setSetting(Self.cardSizeKey, size.rawValue) }
        cardSize = size
    }

    func setShowsBadgesOnCalendar(_ shown: Bool) throws {
        try database.dbQueue.write { db in try db.setSetting(Self.badgesHiddenKey, shown ? "false" : "true") }
        showsBadgesOnCalendar = shown
    }

    private static let cardSizeKey = "streak_card_size"
    private static let badgesHiddenKey = "streak_badges_hidden"

    // MARK: - Streaks

    @discardableResult
    func create(
        name: String, icon: StreakIcon, color: StreakColor, daysPerWeek: Int, today: CalendarDate
    ) throws -> Streak {
        guard canCreate else { throw StreakStoreError.limitReached }
        let streak = Streak(
            id: UUID(), ownerID: ownerID, name: try Self.validName(name), icon: icon, color: color,
            target: StreakTarget(daysPerWeek: daysPerWeek, from: today),
            position: (streaks.map(\.position).max() ?? -1) + 1, updatedAt: .nowForStorage)

        try database.dbQueue.write { db in try StreakRecord(streak).insert(db) }
        streaks.append(streak)
        marks[streak.id] = [:]
        return streak
    }

    /// A new number of days a week applies from `today` on.
    func update(
        id: Streak.ID, name: String, icon: StreakIcon, color: StreakColor, daysPerWeek: Int, today: CalendarDate
    ) throws {
        let index = try index(of: id)
        var streak = streaks[index]
        streak.name = try Self.validName(name)
        streak.icon = icon
        streak.color = color
        if streak.target.value(on: today) != daysPerWeek {
            streak.target.change(to: daysPerWeek, from: today)
        }
        streak.updatedAt = .nowForStorage

        try database.dbQueue.write { [streak] db in try StreakRecord(streak).update(db) }
        streaks[index] = streak
    }

    /// Its marks go with it, by the foreign key's cascade.
    func delete(id: Streak.ID) throws {
        let index = try index(of: id)
        _ = try database.dbQueue.write { db in try StreakRecord.deleteOne(db, key: id.uuidString) }
        streaks.remove(at: index)
        marks[id] = nil
    }

    // MARK: - Marks

    /// On a day already marked, moves its badge to `place`.
    func mark(_ id: Streak.ID, on day: CalendarDate, at place: StreakBadgePlace, today: CalendarDate) throws {
        _ = try index(of: id)
        guard day <= today else { throw StreakStoreError.futureDay }

        try database.dbQueue.write { db in
            try StreakMarkRecord(streakID: id, date: day, place: place).save(db)
        }
        marks[id, default: [:]][day] = place
    }

    /// Marks today, scattered among the day's other badges, or takes today's mark back.
    func toggleToday(_ id: Streak.ID, today: CalendarDate) throws {
        if marks[id]?[today] != nil {
            try unmark(id, on: today)
        } else {
            var generator = SystemRandomNumberGenerator()
            let place = StreakBadgePlace.scattered(among: marks.values.compactMap { $0[today] }, using: &generator)
            try mark(id, on: today, at: place, today: today)
        }
    }

    func moveMark(
        _ id: Streak.ID, from source: CalendarDate, to day: CalendarDate, at place: StreakBadgePlace,
        today: CalendarDate
    ) throws {
        guard marks[id]?[source] != nil else { throw StreakStoreError.notFound }
        guard day <= today else { throw StreakStoreError.futureDay }

        try database.dbQueue.write { db in
            if source != day { try Self.deleteMark(id, on: source, in: db) }
            try StreakMarkRecord(streakID: id, date: day, place: place).save(db)
        }
        marks[id]?[source] = nil
        marks[id]?[day] = place
    }

    func unmark(_ id: Streak.ID, on day: CalendarDate) throws {
        try database.dbQueue.write { db in try Self.deleteMark(id, on: day, in: db) }
        marks[id]?[day] = nil
    }

    private static func deleteMark(_ id: Streak.ID, on day: CalendarDate, in db: Database) throws {
        try db.execute(
            sql: "DELETE FROM streak_marks WHERE streak_id = ? AND date = ?",
            arguments: [id.uuidString, day.description])
    }

    private func index(of id: Streak.ID) throws -> Int {
        guard let index = streaks.firstIndex(where: { $0.id == id }) else { throw StreakStoreError.notFound }
        return index
    }

    private static func validName(_ name: String) throws -> String {
        let name = name.trimmed
        guard !name.isEmpty else { throw StreakStoreError.needsName }
        return name
    }
}

private nonisolated struct StreakRecord: Codable, Sendable, FetchableRecord, PersistableRecord {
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

private nonisolated struct StreakMarkRecord: Codable, Sendable, FetchableRecord, PersistableRecord {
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
