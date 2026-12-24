//
//  AppDatabase.swift
//  Strata
//

import Foundation
import GRDB

/// The schema in `migrator` is the DATABASE_DESIGN.md schema and is treated as locked.
nonisolated struct AppDatabase {
    /// One serialized connection is enough at solo scale. GRDB enables foreign keys on every connection (DATABASE_DESIGN.md invariant 5);
    /// `AppDatabaseTests` asserts it, since the cascades rely on it.
    let dbQueue: DatabaseQueue

    init(_ dbQueue: DatabaseQueue) throws {
        self.dbQueue = dbQueue
        try Self.migrator.migrate(dbQueue)
    }

    /// Application Support resolves inside the sandbox container, the only place a sandboxed app may write freely.
    static func onDisk() throws -> AppDatabase {
        let fileManager = FileManager.default
        let folder = try fileManager
            .url(for: .applicationSupportDirectory,
                 in: .userDomainMask,
                 appropriateFor: nil,
                 create: true)
            .appendingPathComponent("Strata", isDirectory: true)

        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)

        let url = folder.appendingPathComponent("strata.sqlite")
        return try AppDatabase(DatabaseQueue(path: url.path))
    }

    static func inMemory() throws -> AppDatabase {
        try AppDatabase(DatabaseQueue())
    }

    // MARK: - Settings

    func ownerID() throws -> UUID {
        try dbQueue.read { db in
            let value = try String.fetchOne(
                db, sql: "SELECT value FROM settings WHERE key = 'owner_id'")
            guard let value, let uuid = UUID(uuidString: value) else {
                throw DatabaseError(message: "settings.owner_id is missing or not a UUID")
            }
            return uuid
        }
    }

    /// Other projects: the constant area every project without a chosen area lives in.
    func defaultAreaID() throws -> UUID {
        try dbQueue.read { db in
            let value = try String.fetchOne(
                db, sql: "SELECT value FROM settings WHERE key = 'default_area'")
            guard let value, let uuid = UUID(uuidString: value) else {
                throw DatabaseError(message: "settings.default_area is missing or not a UUID")
            }
            return uuid
        }
    }

    // MARK: - Migrations

    static let migrator: DatabaseMigrator = {
        var migrator = DatabaseMigrator()

        migrator.registerMigration("v1") { db in
            // The documented schema, minus `PRAGMA foreign_keys`: it is per-connection, not schema, and GRDB already applies it.
            // Seed rows; home_zone is copied into each placed block's time blob at creation.
            try db.execute(sql: """
                CREATE TABLE blocks (
                    id          TEXT    PRIMARY KEY,          -- UUID
                    owner_id    TEXT    NOT NULL,             -- constant local UUID in v1
                    type        TEXT    NOT NULL,             -- free text; validated in app code

                    parent_id   TEXT        REFERENCES blocks(id) ON DELETE NO ACTION,
                                                              -- containment; NULL = top-level.
                                                              -- nullable FK: only checked when non-null.
                    children    TEXT        CHECK (children IS NULL OR json_valid(children)),
                                                              -- ordered JSON array of child UUIDs

                    time        TEXT        CHECK (time    IS NULL OR json_valid(time)),
                                                              -- calendar types only; NULL for content blocks
                    content     TEXT        CHECK (content IS NULL OR json_valid(content)),
                                                              -- per-type fields

                    updated_at  INTEGER NOT NULL,             -- epoch ms; last-write-wins for v2 sync
                    deleted_at  INTEGER,                      -- epoch ms; NULL = live (soft-delete tombstone)
                    archived_at INTEGER                       -- epoch ms; set only on the block you archive
                );

                CREATE INDEX idx_blocks_parent ON blocks(parent_id);

                -- settings: app-level singletons (NOT blocks — no type/parent/tree role).
                -- Key-value so new settings are inserts, never schema changes.
                CREATE TABLE settings (
                    key   TEXT PRIMARY KEY,
                    value TEXT
                );
                """)

            try db.execute(
                sql: "INSERT INTO settings (key, value) VALUES (?, ?), (?, ?)",
                arguments: [
                    "owner_id", UUID().uuidString,
                    "home_zone", TimeZone.current.identifier,
                ])
        }

        // Written in SQL rather than through `BlockRecord`, so later changes to the Swift types can't alter it.
        migrator.registerMigration("areas") { db in
            let areaID = UUID().uuidString
            let ownerID = try String.fetchOne(db, sql: "SELECT value FROM settings WHERE key = 'owner_id'")
            let now = BlockRecord.epochMilliseconds(Date())

            try db.execute(sql: """
                INSERT INTO blocks (id, owner_id, type, parent_id, children, content, updated_at)
                VALUES (?, ?, 'area', NULL,
                        (SELECT COALESCE(json_group_array(id), '[]') FROM
                            (SELECT id FROM blocks WHERE type = 'project' AND parent_id IS NULL ORDER BY rowid)),
                        '{"title":"Other projects"}', ?)
                """, arguments: [areaID, ownerID, now])

            try db.execute(
                sql: "UPDATE blocks SET parent_id = ?, updated_at = ? WHERE type = 'project' AND parent_id IS NULL",
                arguments: [areaID, now])

            try db.execute(
                sql: "INSERT INTO settings (key, value) VALUES ('default_area', ?)",
                arguments: [areaID])
        }

        migrator.registerStreaks()

        return migrator
    }()
}
