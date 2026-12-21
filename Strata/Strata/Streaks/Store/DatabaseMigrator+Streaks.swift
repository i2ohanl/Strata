//
//  DatabaseMigrator+Streaks.swift
//  Strata
//

import GRDB

nonisolated extension DatabaseMigrator {
    mutating func registerStreaks() {
        registerMigration("streaks") { db in
            try db.execute(sql: """
                CREATE TABLE streaks (
                    id         TEXT    PRIMARY KEY,          -- UUID
                    owner_id   TEXT    NOT NULL,             -- the same constant id as blocks
                    name       TEXT    NOT NULL,
                    icon       TEXT    NOT NULL,             -- by name, from StreakCatalog
                    color      TEXT    NOT NULL,             -- by name, from StreakCatalog
                    targets    TEXT    NOT NULL CHECK (json_valid(targets)),
                                                             -- JSON array of { start_date, days_per_week }
                    position   INTEGER NOT NULL,             -- order on the card
                    updated_at INTEGER NOT NULL              -- epoch ms; last-write-wins for v2 sync
                );

                CREATE TABLE streak_marks (
                    streak_id  TEXT    NOT NULL REFERENCES streaks(id) ON DELETE CASCADE,
                    date       TEXT    NOT NULL,             -- YYYY-MM-DD
                    x          REAL    NOT NULL CHECK (x BETWEEN 0 AND 1),
                    y          REAL    NOT NULL CHECK (y BETWEEN 0 AND 1),
                                                             -- the badge's place in its day box
                    updated_at INTEGER NOT NULL,             -- epoch ms
                    PRIMARY KEY (streak_id, date)
                );
                """)
        }
    }
}
