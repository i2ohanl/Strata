//
//  AppDatabaseTests.swift
//  StrataTests
//

import Foundation
import GRDB
import Testing
@testable import Strata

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

    @Test func parentIndexExists() throws {
        let appDatabase = try AppDatabase.inMemory()

        let indexes = try appDatabase.dbQueue.read { db in
            try db.indexes(on: "blocks")
        }

        let parentIndex = try #require(indexes.first { $0.name == "idx_blocks_parent" })
        #expect(parentIndex.columns == ["parent_id"])
    }

    // MARK: - Invariants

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
            try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM blocks WHERE id = 'a'")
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

    @Test func migratingTwiceDoesNotReseed() throws {
        let appDatabase = try AppDatabase.inMemory()
        try AppDatabase.migrator.migrate(appDatabase.dbQueue)

        let count = try appDatabase.dbQueue.read { db in
            try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM settings")
        }

        #expect(count == 3)
    }

    // MARK: - Areas migration

    @Test func createsOtherProjectsAsTheDefaultArea() throws {
        let appDatabase = try AppDatabase.inMemory()

        let areaID = try appDatabase.defaultAreaID()
        let area = try appDatabase.dbQueue.read { db in
            try #require(try BlockRecord.fetchOne(db, key: areaID.uuidString)).block()
        }

        #expect(area.payload == .area(AreaContent(title: "Other projects")))
        #expect(area.parentID == nil)
        #expect(area.children.isEmpty)
    }

    @Test func movesExistingProjectsIntoOtherProjectsInOrder() throws {
        let dbQueue = try DatabaseQueue()
        try AppDatabase.migrator.migrate(dbQueue, upTo: "v1")
        let ownerID = try dbQueue.read { db in
            try #require(try String.fetchOne(db, sql: "SELECT value FROM settings WHERE key = 'owner_id'"))
        }
        let projects = ["Zebra", "Apple"].map {
            Block(ownerID: UUID(uuidString: ownerID)!, payload: .project(ProjectContent(title: $0)), updatedAt: Date())
        }
        try dbQueue.write { db in
            for project in projects { try BlockRecord(project).insert(db) }
        }

        let appDatabase = try AppDatabase(dbQueue)
        let areaID = try appDatabase.defaultAreaID()

        let (area, parents) = try dbQueue.read { db in
            (try #require(try BlockRecord.fetchOne(db, key: areaID.uuidString)).block(),
             try String?.fetchAll(db, sql: "SELECT parent_id FROM blocks WHERE type = 'project'"))
        }
        #expect(area.children == projects.map(\.id))
        #expect(parents == [areaID.uuidString, areaID.uuidString])
    }
}
