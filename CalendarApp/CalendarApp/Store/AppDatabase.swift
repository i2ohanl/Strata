//
//  AppDatabase.swift
//  CalendarApp
//

import Foundation
import GRDB

/// The app's SQLite database: one file, one connection, one migration.
///
/// v1 is local-only and single-user (CLAUDE.md §3). The schema in `migrator`
/// is the §5 schema pasted verbatim and is treated as locked — it is the
/// source of truth, and this file must stay diffable against it.
nonisolated struct AppDatabase {

    /// Serialized access to the database.
    ///
    /// `DatabaseQueue` runs every read and write on a single connection. At
    /// solo scale §5 establishes that queries "scan in well under a
    /// millisecond", so there is no read contention worth a `DatabasePool`.
    ///
    /// GRDB sets `PRAGMA foreign_keys = ON` on every connection it opens
    /// (`Configuration.foreignKeysEnabled` defaults to `true`), which is what
    /// satisfies §5 invariant 5. `AppDatabaseTests` asserts it rather than
    /// trusting the default, because the archive and delete cascades rely on it.
    let dbQueue: DatabaseQueue

    /// Wraps a connection and brings it up to the current schema version.
    init(_ dbQueue: DatabaseQueue) throws {
        self.dbQueue = dbQueue
        try Self.migrator.migrate(dbQueue)
    }

    /// Opens the on-disk database, creating the file on first launch.
    ///
    /// Application Support resolves inside the app's sandbox container, which
    /// is the only location a sandboxed app may freely write.
    static func onDisk() throws -> AppDatabase {
        let fileManager = FileManager.default
        let folder = try fileManager
            .url(for: .applicationSupportDirectory,
                 in: .userDomainMask,
                 appropriateFor: nil,
                 create: true)
            .appendingPathComponent("CalendarApp", isDirectory: true)

        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)

        let url = folder.appendingPathComponent("calendar.sqlite")
        return try AppDatabase(DatabaseQueue(path: url.path))
    }

    /// A fresh, empty database held in memory. Used by tests so they never
    /// touch the real file.
    static func inMemory() throws -> AppDatabase {
        try AppDatabase(DatabaseQueue())
    }

    // MARK: - Settings

    /// The constant local owner seeded by the v1 migration (§3).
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

    // MARK: - Migrations

    static let migrator: DatabaseMigrator = {
        var migrator = DatabaseMigrator()

        migrator.registerMigration("v1") { db in
            // CLAUDE.md §5, verbatim. The `PRAGMA foreign_keys = ON` that heads
            // the schema there is deliberately omitted: it is a per-connection
            // setting, not schema, and GRDB already applies it on every
            // connection. Putting it in a migration would set it once and prove
            // nothing.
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

            // Seed rows. A migration runs exactly once, which is precisely §3's
            // "a single constant owner_id is generated once and stored in
            // settings, so it becomes the real first user when sync arrives".
            //
            // home_zone is the default authoring/viewing zone, copied into each
            // placed block's time blob at creation (§5).
            try db.execute(
                sql: "INSERT INTO settings (key, value) VALUES (?, ?), (?, ?)",
                arguments: [
                    "owner_id", UUID().uuidString,
                    "home_zone", TimeZone.current.identifier,
                ])
        }

        return migrator
    }()
}
