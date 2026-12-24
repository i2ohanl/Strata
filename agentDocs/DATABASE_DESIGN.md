## Database design

### Shape

**One table for all block types** (streaks aren't blocks; see below)**.**: `parent_id` must be able to point at *any* block regardless of type, and per-type tables cannot express that cleanly. A `type` discriminator plus two JSON blobs carries the per-type variation.

`type` is **free text**, validated by a code-side type registry rather than a DB `CHECK`. Adding a type later is then a code change, never a table rebuild.

Two JSON `TEXT` blobs per row, both validated by `json_valid`:
- `time` — calendar types only; `NULL` for content blocks
- `content` — per-type fields

`children` is an **ordered JSON array of child UUIDs and is the source of truth for display order.** `parent_id` mirrors membership. The two are kept in sync **in app code, inside the same transaction** — there is no DB enforcement of the pair. Any write that updates one must update the other.

Metadata timestamps (`updated_at`, `deleted_at`, `archived_at`) are epoch-millisecond `INTEGER`s. `deleted_at` is unused in v1 — see invariant 3. Calendar dates and times are zero-padded ISO strings inside the `time` blob, alongside a per-block IANA `timezone` name — stored in v1, used in v2.

`created_at` was deliberately dropped. It is not load-bearing.

### Streaks

The one feature outside `blocks`, decided 2026-12-21. A streak holds nothing, sits inside nothing and has no project, and it must be removable without touching the rest. Everything is in `Features/Streaks/`, and `StreakStore` is the only code that reads or writes these tables.

- **`streaks`** has a row per streak. `targets` is a JSON list of `{ start_date, days_per_week }`, one entry per change, so earlier days are still judged by the target they had. It is a list, not a table, because targets change too rarely for two devices to conflict over them.
- **`streak_marks`** has a row per marked day, with the badge's place in its day box as `x` and `y` from 0 to 1. A row per day, rather than a list in the streak, so marks made on two devices both survive v2's last-write-wins.
- **The count is never stored**; `StreakProgress` works it out from the marks.
- `icon` and `color` are names from `StreakCatalog` (`Features/Streaks/BadgeCatalog/`), which lists every symbol and hex code, so either can be changed without touching saved streaks. A name missing from it still loads, with a stand-in look.
- Deleting a streak deletes its marks, by `ON DELETE CASCADE`. Streak edits never go through the undo journal.
- v2 sync has to cover both tables, and will need to record deletions.

### Indexes

One index, on `parent_id`. Tree walks — a project's children, a subtree for cascade or archive — are the hot query, and SQLite does not auto-index foreign key columns.

Deliberately omitted:
- **No index on `owner_id`.** A single constant value has zero selectivity. Add it in v2 when the column actually discriminates.
- **No index on date/time fields.** Day and week queries are overlap tests on instants reassembled from inside the blob, which a single-column index would not serve anyway. At solo scale these scan in well under a millisecond. Revisit with generated columns only if a real dataset ever feels slow.

### Migrations

1. **`v1`** — the schema below and its seed settings.
2. **`areas`** — no schema change. Creates the Other projects area, moves every project with a `NULL` parent into it, and stores its id in `settings.default_area`.

3. **`streaks`** — adds `streaks` and `streak_marks`; nothing else changes. Registered from `Features/Streaks/Store/DatabaseMigrator+Streaks.swift`.

Nested areas needed no migration: a sub-area is an `area` row whose `parent_id` is another area.

### Invariants for anyone writing code against this

1. **`children` and `parent_id` are updated together, in one transaction.** `children` wins on ordering.
3. **Delete is hard, and removes the full subtree.** `Database.deleteSubtree(rootedAt:)` finds the block and everything under it by walking `parent_id`, and removes them in one `DELETE` statement — the foreign key is checked when the statement ends, so no depth-first ordering is needed. Removing the id from the parent's `children` is the caller's, in the same transaction (invariant 1). Nothing is tombstoned in v1 and nothing writes `deleted_at`; the few places that still read it (notifications) see it as always `NULL`. v2 sync is where tombstones and a reaper come back.
4. **Day and week fetches are overlap queries on both bounds** — `start < range_end AND end > range_start`. Never start-date equality; that silently drops multi-day spans.
5. **`PRAGMA foreign_keys = ON` on every connection.** SQLite defaults it off per-connection.
7. **Every write that changes blocks inside a project goes through `BlockStore`'s undo capture.** A new kind of edit must record what it changes (`UndoCapture`), or it can't be undone and the history after it is no longer trustworthy. The exception is the project and area rows themselves: `ProjectStore` creates, edits, moves and deletes them directly, and those changes are not undoable (deleting a project clears the journal). Undo restores rows exactly as stored, and a parent's `children` (and `updated_at`) only — never the rest of the parent's row — so it can't revert a project rename.

### Undo journal

An in-memory stack of edits (`UndoJournal`: undo side and redo side, capped at 100, oldest dropped first), owned by `BlockStore`. Never persisted — there is no history table.

- **An entry is a set of rows, not a kind of edit.** Each entry holds the rows an edit changed, as stored before and after (a created block has no "before", a deleted one no "after"), plus, for each parent whose `children` changed, that column before and after. The journal never looks at a block's type or content, so every type — and any added later — is undone the same way.
- **Captured inside the edit's transaction** (`UndoCapture`: watch the rows before writing, read them again after), and recorded once the transaction commits. An edit that changed nothing records nothing.
- **Applied in one transaction** (`BlockStore.undo()` / `redo()`), with foreign keys deferred to commit so rows can go back in any order. Restored rows and parents get `updated_at` = now, not the old value: an undo is a new change, and v2's last-write-wins would otherwise rank it older than the edit it reverses. If a parent is missing, nothing is written and the entry stays.

**Where it is.** Paths are under `Strata/Strata/`.

- The mechanism, in reading order:
  1. `Core/Foundation/Undo/UndoEntry.swift` — what one undo step holds
  2. `Core/Foundation/Undo/UndoCapture.swift` — how an edit records what it changed; every edit in `BlockStore.swift` uses it
  3. `Core/Foundation/Undo/UndoJournal.swift` — the undo and redo stacks
  4. `Core/Foundation/Stores/BlockStore+Undo.swift` — applies a step and returns an `UndoOutcome`
- From Cmd-Z to the screen:
  1. `App/Commands/UndoCommands.swift` — the menu items; with no page taking them, they fall through to the system's undo
  2. `PageUndo.swift` in `Core/Blocks/ContainerBlocks/Projects/Page/` — what the open page hands the menu
  3. `ProjectPage.swift`, same folder — `undoOrRedo` and `performUndoStep` run the step and refresh the page
  4. `Core/Blocks/BlockEditor/Editing/UndoCaretTarget.swift` — where the caret goes afterwards
- The journal is cleared in `ProjectPage` (leaving the page), `ProjectStore` (deleting a project) and `RootView` (after month view edits).

### Schema

```sql
-- Strata — v1 SQLite schema
-- Single-user, local-only. Sync/users/auth deferred to v2.

PRAGMA foreign_keys = ON;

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
    deleted_at  INTEGER,                      -- epoch ms; unused in v1 (deletes are hard); reserved for v2 sync tombstones
    archived_at INTEGER                       -- epoch ms; set only on the block you archive
);

CREATE INDEX idx_blocks_parent ON blocks(parent_id);

-- settings: app-level singletons (NOT blocks — no type/parent/tree role).
-- Key-value so new settings are inserts, never schema changes.
-- Seed rows: owner_id (the stable local UUID), home_zone (default authoring/
-- viewing IANA zone, copied into each placed block's time blob at creation).
-- Written later: calendar_hidden_projects (JSON array of project ids unticked in
-- the calendar sidebar; absent = all shown), last_used_project (id of the project
-- an item was last created in; the month view's new-item popover starts there),
-- sidebar_area_order (JSON array of top-level area ids, without Other projects, which
-- is always last; a sub-area's order is in its parent's children), sidebar_collapsed_areas
-- (JSON array of the collapsed areas' ids).
-- streak_card_size and streak_badges_hidden (how the sidebar's streak card was left).
-- Written by the "areas" migration: default_area (id of the Other projects area).
CREATE TABLE settings (
    key   TEXT PRIMARY KEY,
    value TEXT
);

-- Added by the "streaks" migration.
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
```

Schema tested against SQLite 3.45.1.

---