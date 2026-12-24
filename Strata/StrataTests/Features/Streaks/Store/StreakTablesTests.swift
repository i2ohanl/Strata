//
//  StreakTablesTests.swift
//  StrataTests
//

import Foundation
import GRDB
import Testing
@testable import Strata

struct StreakTablesTests {
    @Test func theMigrationAddsTheTablesAndLeavesTheRestAlone() throws {
        let dbQueue = try DatabaseQueue()
        try AppDatabase.migrator.migrate(dbQueue, upTo: "areas")
        func stored() throws -> [[Row]] {
            try dbQueue.read { db in
                try ["blocks", "settings"].map { try Row.fetchAll(db, sql: "SELECT * FROM \($0) ORDER BY rowid") }
            }
        }
        let before = try stored()

        _ = try AppDatabase(dbQueue)

        #expect(try stored() == before)
        let columns = try dbQueue.read { db in
            try ["streaks", "streak_marks"].map { try db.columns(in: $0).map(\.name) }
        }
        #expect(columns == [
            ["id", "owner_id", "name", "icon", "color", "targets", "position", "updated_at"],
            ["streak_id", "date", "x", "y", "updated_at"],
        ])
    }

    @Test func aMarkNeedsItsStreakAndAPlaceInsideTheBox() throws {
        let database = try AppDatabase.inMemory()
        try database.dbQueue.write { db in
            try db.execute(sql: """
                INSERT INTO streaks (id, owner_id, name, icon, color, targets, position, updated_at)
                VALUES ('a', 'owner', 'Gym', 'gym', 'red', '[]', 0, 0)
                """)
        }
        func insertMark(streakID: String, x: Double) throws {
            try database.dbQueue.write { db in
                try db.execute(
                    sql: "INSERT INTO streak_marks (streak_id, date, x, y, updated_at) VALUES (?, '2027-01-10', ?, 0.5, 0)",
                    arguments: [streakID, x])
            }
        }

        #expect(throws: DatabaseError.self) { try insertMark(streakID: "missing", x: 0.5) }
        #expect(throws: DatabaseError.self) { try insertMark(streakID: "a", x: 1.5) }
        try insertMark(streakID: "a", x: 0.5)
        #expect(throws: DatabaseError.self) { try insertMark(streakID: "a", x: 0.6) }
    }
}
