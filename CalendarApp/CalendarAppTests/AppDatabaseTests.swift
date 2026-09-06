//
//  AppDatabaseTests.swift
//  CalendarAppTests
//

import Foundation
import GRDB
import Testing
@testable import CalendarApp

/// Proves the CLAUDE.md §5 schema reaches SQLite as written, and that the
/// constraints it relies on are actually live.
struct AppDatabaseTests {

    // MARK: - Schema

    @Test func migrationCreatesBothTables() throws {
        let appDatabase = try AppDatabase.inMemory()

        let (hasBlocks, hasSettings) = try appDatabase.dbQueue.read { db in
            (try db.tableExists("blocks"), try db.tableExists("settings"))
        }

        #expect(hasBlocks)
        #expect(hasSettings)
    }

    @Test func blocksTableHasEveryColumn() throws {
        let appDatabase = try AppDatabase.inMemory()

        let columns = try appDatabase.dbQueue.read { db in
            try db.columns(in: "blocks").map(\.name)
        }

        #expect(columns == [
            "id", "owner_id", "type", "parent_id", "children",
            "time", "content", "updated_at", "deleted_at", "archived_at",
        ])
    }

    /// §5: the one index that exists, because tree walks are the hot query.
    @Test func parentIndexExists() throws {
        let appDatabase = try AppDatabase.inMemory()

        let indexes = try appDatabase.dbQueue.read { db in
            try db.indexes(on: "blocks")
        }

        let parentIndex = try #require(indexes.first { $0.name == "idx_blocks_parent" })
        #expect(parentIndex.columns == ["parent_id"])
    }

    // MARK: - Invariants

    /// §5 invariant 5. SQLite defaults this off per-connection; GRDB turns it
    /// on. The cascades depend on it, so it is asserted rather than assumed.
    @Test func foreignKeysAreEnabled() throws {
        let appDatabase = try AppDatabase.inMemory()

        let enabled = try appDatabase.dbQueue.read { db in
            try Bool.fetchOne(db, sql: "PRAGMA foreign_keys")
        }

        #expect(enabled == true)
    }

    @Test func rejectsParentPointingAtNothing() throws {
        let appDatabase = try AppDatabase.inMemory()

        #expect(throws: DatabaseError.self) {
            try appDatabase.dbQueue.write { db in
                try db.execute(
                    sql: """
                        INSERT INTO blocks (id, owner_id, type, parent_id, updated_at)
                        VALUES (?, ?, ?, ?, ?)
                        """,
                    arguments: ["a", "owner", "event", "does-not-exist", 0])
            }
        }
    }

    /// The nullable FK is only checked when non-null, so a top-level block is
    /// allowed to have no parent at all.
    @Test func allowsNullParentForTopLevelBlocks() throws {
        let appDatabase = try AppDatabase.inMemory()

        try appDatabase.dbQueue.write { db in
            try db.execute(
                sql: """
                    INSERT INTO blocks (id, owner_id, type, parent_id, updated_at)
                    VALUES (?, ?, ?, NULL, ?)
                    """,
                arguments: ["a", "owner", "event", 0])
        }

        let count = try appDatabase.dbQueue.read { db in
            try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM blocks")
        }
        #expect(count == 1)
    }

    @Test(arguments: ["children", "time", "content"])
    func rejectsMalformedJSON(column: String) throws {
        let appDatabase = try AppDatabase.inMemory()

        #expect(throws: DatabaseError.self) {
            try appDatabase.dbQueue.write { db in
                try db.execute(
                    sql: """
                        INSERT INTO blocks (id, owner_id, type, updated_at, \(column))
                        VALUES (?, ?, ?, ?, ?)
                        """,
                    arguments: ["a", "owner", "event", 0, "not json"])
            }
        }
    }

    @Test(arguments: ["children", "time", "content"])
    func acceptsValidJSON(column: String) throws {
        let appDatabase = try AppDatabase.inMemory()

        try appDatabase.dbQueue.write { db in
            try db.execute(
                sql: """
                    INSERT INTO blocks (id, owner_id, type, updated_at, \(column))
                    VALUES (?, ?, ?, ?, ?)
                    """,
                arguments: ["a", "owner", "event", 0, #"{"ok":true}"#])
        }
    }

    // MARK: - Seeds

    @Test func seedsOwnerIdAsAUUID() throws {
        let appDatabase = try AppDatabase.inMemory()

        let value = try appDatabase.dbQueue.read { db in
            try String.fetchOne(db, sql: "SELECT value FROM settings WHERE key = 'owner_id'")
        }

        let ownerID = try #require(value)
        #expect(UUID(uuidString: ownerID) != nil)
    }

    @Test func seedsHomeZoneAsAKnownTimeZone() throws {
        let appDatabase = try AppDatabase.inMemory()

        let value = try appDatabase.dbQueue.read { db in
            try String.fetchOne(db, sql: "SELECT value FROM settings WHERE key = 'home_zone'")
        }

        let homeZone = try #require(value)
        #expect(TimeZone(identifier: homeZone) != nil)
    }

    /// The migration runs once, so re-migrating an existing database must not
    /// insert a second owner_id — §3 depends on it being a single constant.
    @Test func migratingTwiceDoesNotReseed() throws {
        let appDatabase = try AppDatabase.inMemory()
        try AppDatabase.migrator.migrate(appDatabase.dbQueue)

        let count = try appDatabase.dbQueue.read { db in
            try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM settings")
        }

        #expect(count == 2)
    }
}
