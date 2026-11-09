# CLAUDE.md — Strata

Context brief for coding agents. Read this before proposing or writing anything.

---

## 1. What this is

A single-user, local-first desktop calendar and task manager, built for one person's own use on Apple devices (with possible small-group sharing much later).

It exists because existing calendars — Google Calendar in particular — get five things wrong for this user:

- Rigid grouping (one flat list of calendars, no real containment)
- Poor view flexibility (you get what you're given)
- No way to sketch out a day without creating real events
- No priority visibility
- No soft or elastic time blocks — everything is a hard-edged appointment

Two ideas are borrowed from Notion:

1. **Everything is a block** with a `type` discriminator — uniform substance.
2. **Blocks contain other blocks** — containment via a parent pointer.

The goal is a calendar shaped around how *this one person* actually plans, not a generalised product. When a design choice is between "general and flexible" and "specific and correct for this user", choose the latter.

There is a secondary goal: the project is a learning vehicle toward AI engineering work. This does **not** mean bolting AI into the app early — see the phase plan.

---

## 2. Tech stack and why

| Layer | Choice |
|---|---|
| Shell / UI | Swift + SwiftUI (native macOS) |
| Persistence | SQLite via **GRDB** |
| AI sidecar (v3) | FastAPI + Anthropic API, separate service |

**Why native Swift/SwiftUI.** The first decision was Electron + React + TypeScript + better-sqlite3. That was reconsidered and overturned. This is a personal tool running on the author's own Apple hardware, so native buys the best possible macOS experience: WidgetKit, EventKit, real system fidelity, correct window and keyboard behaviour. Cross-platform packaging cannot match that, and the usual reason to accept the compromise — shipping to many platforms — does not apply here.

**Why GRDB over SwiftData.** The schema is hand-crafted and deliberate (see §5). SwiftData wants to own the persistence model and would fight or erase those decisions. GRDB is a thin, well-behaved layer over SQLite that leaves the schema exactly as written.

**Swift enums with associated values** map the eight-type block union more cleanly than a TypeScript discriminated union would. This was a bonus of the switch, not the reason for it.

**Why the AI work is a separate sidecar.** Keeping AI in a standalone FastAPI + Anthropic service makes the shell language *orthogonal* to the AI engineering goal. The Swift decision therefore costs nothing on that front. It also means a future TypeScript/React **web shell** could talk to the same sidecar without duplicating any AI work.

---

## 3. Development phases

**v1 — local only.** SQLite on disk, all operations standalone. No users, no auth, no network. A single constant `owner_id` is generated once and stored in settings, so it becomes the real first user when sync arrives.

**v2 — cloud sync + cross-device.** This is why `updated_at` and a per-block IANA timezone name are stored from day one even though nothing reads them in v1. They are load-bearing for sync and cannot be reconstructed retroactively. The `deleted_at` column is kept in the schema too, but **v1 never writes it**: deletes are hard (§5 invariant 3), because with no other device there is nothing to tell about a deletion. Two read paths still filter on it (`Database.reminderInputs` and `ReminderPlanner`), and `deleteSubtree` sweeps up any row that carries one; with nothing writing it, all three are inert. v2 sync will bring tombstones back, with a reaper, when a deletion has to reach another device.

**v3 — AI features**, via the sidecar.

### Current position (v1, in progress)

The v1 spec and schema are locked and the app is partly built. Work is going in one feature at a time (§6). Status as of 2026-10-28:

**Built and working on `main`**
- Skeleton, GRDB, the v1 migration (`blocks` and `settings`), and the stores (`BlockStore` for operations every block shares, `ProjectStore` for projects).
- **Projects:** sidebar list, New Project dialog (name, description, colour from a fixed palette), project page with a header (title, description, "Updated" date, delete behind a confirmation). The header edits in place: the title and description are text fields saved on Return or when focus leaves, and a thin colour bar before the title opens the swatch popover. There is no edit dialog.
- **Content blocks on the project page:** `text`, `header_2`, `todo` and `note` rows; edit in place (saved on a typing pause and when focus leaves), Return splits or continues, Backspace at the start merges, arrow keys cross blocks, drag to reorder, and a `/` menu for `text`, `header_2` and `todo`. Deletes are **hard**: the block and everything inside it are removed for good.
- **Undo / redo** (Edit ▸ Undo and Redo, Cmd-Z and Shift-Cmd-Z) for every edit to blocks on the project page, typing included. One global stack, in memory only, 100 entries at most, cleared when the app quits, when the project page is left, and when a project is deleted. A burst of typing — saved on the typing pause — is one undo step. Project-level changes (rename, recolour, delete) are not undoable. The mechanism is in §5, "Undo".
- **Upcoming rail** (right side of the project page): the project's events, tasks and clouds grouped as Today, Tomorrow, This week and an expandable Later. Today and Tomorrow lay events and clouds on a shared linear clock (30 min = one task row), side by side when they overlap, with a "now" line and hatching over elapsed time. Tasks can be ticked off, and a click on a row opens it to edit (below).
- **Create-item popup** (`CalendarItemDialog`, opened from the rail's "+"): a tab each for task, event and cloud; title; colour (the project's until one is picked); the type's own rows — a task's due date and optional time, an event's Timed switch with start and end or, untimed, a date and a duration (30 min when left blank), a cloud's start and end — plus location, a Project menu and notes. It is styled like `ProjectDialog`. Creation goes through `BlockStore.insertChild`; a cloud that overlaps any other cloud, in any project, is refused with the name of the one it hits (§4).
- **Edit / delete popup:** clicking a row of the upcoming rail (anywhere but a task's box) opens `CalendarItemDialog` in edit mode — the create popup with everything filled in (`CalendarItemDraft(editing:)`). The type and the project are fixed (conversion and moving between projects are deferred), and a Delete button (behind a confirmation) joins the footer. Save goes through `BlockStore.updateCalendarItem`, which keeps the block's id, place and a task's done state, and re-runs the cloud overlap check ignoring the cloud itself; Delete is the usual hard `deleteChild`. Both are undoable from the project page. The page reloads its rail through `itemsRevision`, since an edit leaves the project's `children` unchanged. The edited item is left out of the preview's blocks, because the draft stands in for it.
- **Calendar preview** (the strip down the right of the create-item popup; `Views/Calendar/ItemDialog/CalendarPreview/`): a scrolling view of the days the new item covers — its own day for a task or untimed event, every day from start to end for a timed event or cloud, at most 31 — showing the **chosen project's** events, tasks and clouds on a real clock. It is the rail's rows at the rail's scale (30 min = one task row), but each placed block sits at its own minute, so a 2pm end and a 4pm start leave two hours of space. Overlapping blocks go side by side in columns; untimed events and tasks sit in a strip at the top of their day. The item being created is drawn among them with a white border, and re-draws as its fields change; a blank title reads "New event" and the like, and nothing is drawn while the end isn't after the start. Today has a "now" line in the project's colour. Hovering a block opens a small popover above it with its whole name and its times. On opening, and whenever the start moves, it scrolls to an hour above the start; with no time it goes to the very top, where the untimed strip is. Read-only. The layout (`CalendarPreviewLayout`) is pure logic in `Models/Schedule/`; changing the Project menu reloads the blocks.
- **Notifications** (`Models/Reminders/`, `Services/Notifications/`): events and tasks raise a system notification — 30 minutes before a placed one starts, or at 08:00 on its day when it has no time; clouds and content blocks never do. Reminders already past are skipped, not fired late. The policy is hardcoded in `BuiltInReminderPolicy` behind the `ReminderPolicy` protocol (`rule(for:)` → `ReminderRule`), which is the one seam the planned settings plug into; nothing is stored for it yet. `ReminderPlanner` (pure) turns blocks into the list that should be pending (nearest 60, the system caps at 64); `NotificationScheduler` replaces what is pending with that list; `NotificationSync` watches the `blocks` table (`Database.reminderInputs`, which reads only events and tasks from yesterday on and honours the archive ancestor walk) and replans on a real change and whenever the app comes to the front. No write path has to tell it anything — create, delete, tick, undo and a later edit all show up as a changed table. It is skipped in test runs (`RunEnvironment.isRunningTests`), since the tests are hosted by the app.
- Unit tests for models, stores (including editing calendar items), the undo journal, slash commands, the upcoming grouping, the create-item draft, the calendar preview's layout and notifications.

**Not built yet**
- The calendar views (Month / Week / Day, Fill / List), the untimed strip, sketch mode, project visibility filtering, and the "No project" row.
- Opening a `note` as its own page, so `/note` is not offered yet; nested children are not rendered, so blocks can't move between parents.
- Archive UI, the cloud overlap check when a cloud is dragged on a calendar (creating or editing one is checked), and everything under "Deferred".

**Open questions, not yet ruled on**
- The rail hides overdue unticked tasks.
- "This week" runs from the day after tomorrow to a week after tomorrow.
- The calendar preview shows only the chosen project's items, but the cloud overlap check looks at every project's clouds — so a cloud can be refused for overlapping one the preview doesn't show.

**Smaller decisions already made**
- Projects are listed in insertion order (`ORDER BY rowid`).
- A project's colour is stored as a lowercase hex string (`"#84e3c8"`), never as an asset name.
- The project page shows only an "Updated" date; `created_at` stays dropped.
- No markdown shortcuts in text blocks.
- New content block types get the default 12 pt row spacing; consecutive `todo`s sit 4 pt apart.
- Calendar preview: a task, or an event shorter than 30 min, is drawn 30 min tall; the new item has a solid white 2 pt border (rounded ends for a cloud); the "now" line has no time label; a block's colour is its own, else the project's (`Block.ownColor`, shared with the rail).

### To do and to discuss

Nothing here is decided or designed yet.

- **Crowded calendar preview.** With three or more blocks side by side the columns get too narrow, and titles and times collapse into "…" so nothing can be read. Find a workaround, and experiment with the size of the create-item popup (today the form is 520 pt wide and the preview 260 pt). The hover card is only a partial answer, since it needs a hover per block.
- **A new kind of calendar block.** Something like an event, but where an event is meant for meetings and seminars, this is for things like hackathons: it spans several days without really occupying a whole block of the calendar, so it would be drawn as a line of colour alongside the length of the calendar rather than as a block. Discuss how to accommodate it — including whether it is a new block type, which would be a ninth (§4 lists eight), or something else — and what to call it; it has no name yet. Per §6, define the feature before designing any data model.

---

## 4. v1 scope

### The eight block types

Sketch is deliberately **not** a ninth type — see the end of this section.

#### Calendar blocks — have a `time` blob, render on the calendar

**`event`** — a span.
- `time` placed: `{ start_date, start_time, end_date, end_time, timezone }`
- `time` unplaced: `{ start_date, duration }` (duration in minutes; unplaced means the time keys are absent, and so is `timezone`)
- `content`: `title`, `color`, `description`, `location`

**`task`** — a point in time with a done state. Solves "a 1-minute phone call shouldn't have to be a 30-minute event". Renders as a **line**, not a block.
- `time` placed: `{ date, time, timezone }`
- `time` unplaced: `{ date }`
- `content`: `title`, `color`, `description`, `done`

**`cloud`** — a coloured background band for elastic life-areas: study, cooking, self-care. Events sit freely on top of it. The app **never arbitrates** — it shows you the tradeoff and you decide. Opens into a detail window like an event and can hold child notes.
- `time`: always placed, `{ start_date, start_time, end_date, end_time, timezone }`
- `content`: `title`, `color` (normally set), `description`, `location`

#### Content blocks — no `time`, live inside a parent's tree

**`note`** — an openable page. Contains only content blocks: `text`, `header_2`, `todo`, and other `note`s (recursive). **Cannot contain calendar blocks.**
- `content`: `title`

**`todo`** — a single checklist line. Has no date; if it needs one it should become a `task` (conversion is deferred).
- `content`: `text`, `done`

**`text`** — a run of writing. Plain string in v1; rich text is deferred and accepted as a small future migration.
- `content`: `text`

**`header_2`** — a second-level heading. Same shape as `text`, but a standalone type so the two can diverge independently. Lives wherever `text` can.
- `content`: `text`

#### Container

**`project`** — a bounded, nameable thing with an end: "course XYZ homework", "someone's birthday". Explicitly **not** an open-ended life area — those are clouds. An openable page whose body is its child tree; can contain any block type.
- `content`: `title`, `color`, `description`

#### Sketch — not a type

Sketches live **only** in sketch-mode session state. They never hit storage. They convert to events before they become rows. Do not model them, do not add a table, do not add a type. This is settled.

### Views

- **Ranges:** Month, Week, Day.
- **Modes:** Fill and List, toggled per day-box. Fill renders events as coloured blocks, tasks as coloured lines, clouds as background bands. List renders a list. **Mode is global and sticks across range switches.**
- **Untimed strip:** untimed events and untimed tasks have no Fill representation. They live in a strip at the top, as a list, in all views. The grid draws placed things; the strip holds unplaced things.
- **Sketch mode:** a toggle for roughing out a day (pencil → marker). Purely temporary. Sketches are discarded or committed within a single sketch-mode session — there is no revisiting a sketch on a later day. Leaving sketch mode with uncommitted sketches requires a confirm; a refresh wipes them.
- **Project surface:** a project list with visibility toggles (v1 behaviour is **filter** — hide non-selected). Clicking a project opens it as a page listing its events, tasks, clouds and notes. Events/tasks/clouds can be created from the project page and need at least a date. Sketch creation is calendar-only. Anything with no date isn't calendar-bound — it's project content, i.e. a `todo` or a `note`.

### Rules and derived behaviour

**Parenting is containment.** Single parent via `parent_id`, cascading on delete and archive.
- Top-level events, tasks and clouds: `parent_id` is their project, or `NULL` if none. This knowingly **fuses containment with project-membership** for events. The later multi-project migration untangles it into a link table.
- `note` / `todo` / `text` / `header_2`: parent is the containing note, project, event or cloud.

**Project membership (v1):** a single project, expressed via `parent_id`. **No link table in v1.** Deleting or archiving a project cascades to its events.

**Colour is derived:** displayed colour = the block's own `color` if set → else the project's colour → else a neutral default. For events, an own colour is a rare override (the project usually wins). For clouds, an own colour is normally set.

**Archive is a derived cascade.** `archived_at` is set **only on the block you archive** — any block, whether one event, one note, or a whole project. A block counts as archived if its own flag is set **or any ancestor's is**, computed by walking parents at read time. The flag is **never written down the tree.** Un-archiving is therefore one write, and children reappear except any that still carry their own flag. Archive **hides**, never deletes — it stays reversible.

**Overlap:** only **clouds** forbid same-type overlap — no two clouds may overlap. Events, tasks, and every cross-type combination stack freely and render side by side. The overlap check runs only when creating or moving a cloud. At single-user scale, loading the day's clouds and comparing in code is fine; no index is needed.

**Time storage:** all time fields live inside the `time` JSON blob, with date and time as **separate keys** — not fused timestamps. Unplaced means the key is absent. Chosen over split columns for v1; migrating to real columns later is acceptable if it ever bites. At this scale there is no query-performance concern.

### Deferred — explicitly parked, do not build

- Cloud capacity / percentage constraints
- Overlapping clouds
- Project archival behaviour refinements
- Subscribed or imported external calendars (Google/Apple accepted as an *import source* only — rejected as a backing store)
- Month + Fill rendering (likely a meaningless-scale colour smear)
- Three-state project visibility (visible / muted-border-only / hidden)
- Block-type conversions (e.g. `todo` → `task`)
- Priority (numeric scale, rendered as opacity; hue is reserved for projects, so the two compose cleanly)
- Event-overlap warnings
- Multi-project membership + link table
- Rich text
- User-defined tags
- Custom properties
- Sync, users, auth (v2)

---

## 5. Database design

### Shape

**One table for all eight block types.** The reason is specific: `parent_id` must be able to point at *any* block regardless of type, and per-type tables cannot express that cleanly. A `type` discriminator plus two JSON blobs carries the per-type variation.

`type` is **free text**, validated by a code-side type registry rather than a DB `CHECK`. Adding a type later is then a code change, never a table rebuild.

Two JSON `TEXT` blobs per row, both validated by `json_valid`:
- `time` — calendar types only; `NULL` for content blocks
- `content` — per-type fields

`children` is an **ordered JSON array of child UUIDs and is the source of truth for display order.** `parent_id` mirrors membership. The two are kept in sync **in app code, inside the same transaction** — there is no DB enforcement of the pair. Any write that updates one must update the other.

Metadata timestamps (`updated_at`, `deleted_at`, `archived_at`) are epoch-millisecond `INTEGER`s. `deleted_at` is unused in v1 — see invariant 3. Calendar dates and times are zero-padded ISO strings inside the `time` blob, alongside a per-block IANA `timezone` name — stored in v1, used in v2.

`created_at` was deliberately dropped. It is not load-bearing.

### Indexes

One index, on `parent_id`. Tree walks — a project's children, a subtree for cascade or archive — are the hot query, and SQLite does not auto-index foreign key columns.

Deliberately omitted:
- **No index on `owner_id`.** A single constant value has zero selectivity. Add it in v2 when the column actually discriminates.
- **No index on date/time fields.** Day and week queries are overlap tests on instants reassembled from inside the blob, which a single-column index would not serve anyway. At solo scale these scan in well under a millisecond. Revisit with generated columns only if a real dataset ever feels slow.

### Invariants for anyone writing code against this

1. **`children` and `parent_id` are updated together, in one transaction.** `children` wins on ordering.
2. **Archive is never written down the tree.** Set the flag on the archived block only; resolve archived-ness by ancestor walk at read time.
3. **Delete is hard, and removes the full subtree.** `Database.deleteSubtree(rootedAt:)` finds the block and everything under it by walking `parent_id`, and removes them in one `DELETE` statement — the foreign key is checked when the statement ends, so no depth-first ordering is needed. Removing the id from the parent's `children` is the caller's, in the same transaction (invariant 1). Nothing is tombstoned in v1 and nothing writes `deleted_at`; the few places that still read it (notifications) see it as always `NULL`. v2 sync is where tombstones and a reaper come back.
4. **Day and week fetches are overlap queries on both bounds** — `start < range_end AND end > range_start`. Never start-date equality; that silently drops multi-day spans.
5. **`PRAGMA foreign_keys = ON` on every connection.** SQLite defaults it off per-connection.
6. **Never persist a sketch.**
7. **Every write that changes blocks inside a project goes through `BlockStore`'s undo capture.** A new kind of edit must record what it changes (`UndoCapture`), or it can't be undone and the history after it is no longer trustworthy. The exception is the project rows themselves: `ProjectStore` creates, renames, recolours and deletes them directly, and those changes are not undoable (deleting a project clears the journal). Undo restores rows exactly as stored, and a parent's `children` (and `updated_at`) only — never the rest of the parent's row — so it can't revert a project rename.

### Undo

An in-memory stack of edits (`UndoJournal`: undo side and redo side, capped at 100, oldest dropped first), owned by `BlockStore`. Never persisted — there is no history table.

- **An entry is a set of rows, not a kind of edit.** Each entry holds the rows an edit changed, as stored before and after (a created block has no "before", a deleted one no "after"), plus, for each parent whose `children` changed, that column before and after. The journal never looks at a block's type or content, so every type — and any added later — is undone the same way.
- **Captured inside the edit's transaction** (`UndoCapture`: watch the rows before writing, read them again after), and recorded once the transaction commits. An edit that changed nothing records nothing.
- **Applied in one transaction** (`BlockStore.undo()` / `redo()`), with foreign keys deferred to commit so rows can go back in any order. Restored rows and parents get `updated_at` = now, not the old value: an undo is a new change, and v2's last-write-wins would otherwise rank it older than the edit it reverses. If a parent is missing, nothing is written and the entry stays.
- **A new edit ends the redo side.** Clearing happens in the UI, when the page is left, not in the journal.

The project page drives it (`ProjectPage`): it makes every field save pending words first (`TextSaveFlusher`), takes focus off the fields so they follow what is stored, then on the next turn applies the undo, reloads the page from the parent as written, and puts the caret in the block that changed (`UndoCaretTarget`). Edit ▸ Undo/Redo are replaced (`UndoCommands`) because the system's would undo one field's typing alone; with a dialog open they fall back to the system's.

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
CREATE TABLE settings (
    key   TEXT PRIMARY KEY,
    value TEXT
);
```

Schema tested against SQLite 3.45.1.

---

## 6. How to work on this project

These are working preferences, and they matter as much as the technical content above.

- **One step at a time.** Do not jump ahead to solutions. Do not produce multi-section proposals, data models, or schemas unless explicitly asked for them. Ask questions and stay on the current step.
- **Announce each step before and after.** When work has been split into steps, the author won't remember the breakdown by the time a later step comes round. Before implementing a step, say which step it is — its number, what it covers, and why. After finishing it, say what the step was and what was actually done (including anything deviating from the plan or left out), then say what the next step is. Restate the step in full each time; never refer to it only by number.
- **Features are defined before data models are designed.** This is a lesson from an actual misstep earlier in the project — a data model was designed before the features it had to serve were settled, and it had to be redone.
- **Decisions are made deliberately, with stated rationale, before implementation begins.** If a decision hasn't been made yet, say so and ask; don't pick one silently and build on it.
- **Deferred means deferred.** If something is on the deferred list, don't design for it, don't leave hooks for it, and don't argue for pulling it forward unless there's a concrete reason the current step is blocked without it.
- **Commits are made by the author, never by the agent.** Do not run `git commit`, `git add`, `git push`, or `git commit --amend`. Leave finished work in the working tree and describe what changed; staging, the commit, and its message are done by hand. Approval to *do* a step is not approval to commit it — this holds even when the work is finished and verified.

### Code layout and naming conventions

Settled in the readability pass (2026-10). Follow them when adding or changing code, and don't let files drift back.

**Folders** (under `Strata/Strata/`; the Xcode target uses synchronized folders, so a file placed in a folder is in the target — no project edits):
- `App/` — entry point, root view and app-level wiring (`StrataApp`, `RootView`, `UndoCommands`, `RunEnvironment`).
- `Services/` — code that talks to something outside the app. `Services/Notifications/` is the system side of reminders: the scheduler, the sync that watches the `blocks` table, and the wrappers around `UNUserNotificationCenter`. The pure planning logic is in `Models/Reminders/`.
- `Models/` — pure values and logic with no SwiftUI or GRDB: blocks, content and time types, dates, palette, `RailTimelineGroups`, and notification planning. If a type has no UI in it, it lives here, not in `Views/`.
- `Store/` — everything that touches SQLite or GRDB, plus the stores built on it.
- `Views/Blocks/`, `Views/Calendar/`, `Views/Projects/` — feature views. `Views/Calendar/ItemDialog/` is the create-item popup, with the calendar preview in its `CalendarPreview/` folder. `Views/Shared/` — views, styles and extensions used across features, split into `Color/` (the three-tier colour system and the colour helpers), `Swatches/` (the palette-picking views) and `Styles/` (button and dialog-field styling).
- A view with several private subviews of its own gets a folder named after it (`Views/Projects/UpcomingRail/`), with one file per subview.
- **Folders are split again by how the files are used**, so no folder holds more than about ten files. `Models/` → `Blocks/` (`CalendarBlocks/`, `ContentBlocks/`: one file per type's content and time), `Time/`, `Text/`, `ColorPalette/`, `Schedule/`, `Reminders/`, `Undo/`. `Store/` → `Database/` (connection, record, subtree delete), `Stores/` (`BlockStore`, `ProjectStore`), `Undo/` (journal and capture). `Views/Blocks/` → `ContentBlocks/` (one view per content block type), `Rows/` (the row and gutter), `Editing/` (text field, caret, focus, save flushing), `SlashMenu/`; `BlockList` sits at the top. `Views/Projects/` → `Page/`, `Sidebar/`, `Dialog/`, `UpcomingRail/`. Put a new file in the folder whose purpose it serves; add a folder only when a group has no home.
- **Tests** mirror the same sub-folders (`StrataTests/Store/Stores/BlockStoreTests.swift`); `Support/` stays flat.

**One primary type per file.** The file is named after the type (`BlockGutter.swift` holds `BlockGutter`). An extension is named `Type+Purpose.swift` (`View+SlashMenuHost.swift`).
- A type nested inside another stays with it (`RailDayRows.Row`, `RailDayRows.OverlapGroup`, `OverlapGroupRow.Placed`).
- A tiny `private` helper used by exactly one other type may share that type's file (`MonthKey` in `UpcomingRail.swift`). The moment a second file needs it, give it its own file and drop `private`.
- A closely related family of plain value types may share a file only when they're meaningless apart (`BlockType.swift`). Anything with its own behaviour or reuse gets its own file.
- Don't add an unrelated type to an existing file because it's convenient.

**Size.** Treat roughly 300 lines as the signal to look for a split — extract subviews or helpers rather than letting a file grow. Long existing files (`BlockTextField`, `BlockStore`, `ProjectPage`) are accepted as they are; don't churn them without a reason.

**Names say what a thing is, not just where it sits.**
- Avoid vague defaults (`ContentView`, `Utils`, `Helpers`, `Manager`) and don't overload "Content": `EventContent`, `TodoContent` and the like are a block's `content` blob, `ContentBlockView` draws a content block, `ProjectBlocksPane` is a project's block list.
- Keep data and UI distinct in the name: `RailTimelineGroups` is the data, `UpcomingRail` the view.
- Name a type for everything it does (`FocusedFieldCaret` both reads and places the caret), not a half of it.

**Tests** mirror source: one suite per file, the file named after the type under test (`ClockTimeTests.swift`). Helpers shared between suites go in `StrataTests/Support/` as internal functions, not `private` in one suite's file. Don't leave Xcode template files behind.

**Access levels.** Default to `private`; widen to internal only when another file needs it. A type split out of a file loses `private` by necessity — keep its own helpers private.

**Moving and renaming files.** Use plain `mv`, never `git mv` (it stages — see the commits rule above). Update every reference, including comments and file header comments, then build and run the tests; a layout change must not change behaviour. If a rename is a naming choice and not obvious, ask first.

### Interface colour and opacity: the three tiers

Settled 2026-10-15, so that a later visual overhaul means editing a few definitions, not every view. **No view contains a literal interface colour (`.red`, `.black`) or a bare opacity number (`0.25`).** The app is dark-mode only; light mode is out of scope. The three tiers live in `Views/Shared/Color/`, and each file's header comment repeats its own usage rules:

1. **Colours** — `Color+Base.swift`. Opaque colours only, named for what they represent (`.danger`, `.draftBorder`, `.onDarkFill`), plus the shade bases (`.shadeDark`, `.shadeLight`, `.shadeNeutral`) that tier three builds on. **Never any opacity.** Views don't use the shade bases bare.
2. **Strengths** — `Strength.swift`. Named opacity levels with no colour, ordered quiet to loud: `faint` 0.08, `subtle` 0.15, `soft` 0.25, `medium` 0.5, `firm` 0.65, `strong` 0.8. Write `.opacity(.soft)`, never `.opacity(0.25)`. `nil` means fully opaque (`.opacity(isHovered ? .strong : nil)`). The scale is deliberately short: a value between two levels snaps to the nearer one; add a level only when something really can't live on the scale.
3. **Combinations** — `Color+Pairings.swift`. A fixed, shared pairing of one tier-one colour and one strength, named for the job it does (`.scrim`, `.dropShadow`, `.outline`, `.fieldBorder`, `.fieldFill`, `.insetPanel`, `.hoverHighlight`, `.pressShade`, `.onLightFill`).

**Which to reach for, in order:**
- Drawing the interface around the content (dialogs, fields, buttons, borders, shadows)? Use a **tier-three** combination. If none fits and the pairing is shared, add one there, built only from a colour and a strength, with a comment saying what it represents.
- A strength on a colour that varies, such as a project's or a block's? Use **tier two** in the view: `color.opacity(.soft)`. There is no combination to name.
- Need the bare colour, and no role says what it is? Add a **tier-one** role, named for its meaning, with a comment.
- Don't tune a combination for one view (`.scrim.opacity(0.6)`); if a view really needs different, that is a second combination.
- **Out of scope for the tiers:** the project palette and anything derived from a block's own colour (`Color(stored:)`, `Block.ownColor`, `Color.neutralDefault`) — that is the user's data, not interface colour — and system styles that already adapt (`.primary`, `.secondary`, `.tint`, `.quaternary`, materials). A `1` or `0` that means shown or hidden (`BlockRow`'s visibility) is not a strength.
- Spacing, corner radii and type sizes are still literals. The same layering is planned for them only when the design overhaul is close.

### Planned refactor: shared page model (do this when the `note` page is built)

`ProjectPage` currently owns the block-editing actions (`setText`, `toggleDone`, `changeType`, `split`, `insert`, `merge`, `deleteBlock`, `move`), the state behind them (`contentBlocks`, `editError`, `caretRequest`, `saveFlusher`, `releaseFocusToken`), and the undo flow (`pageUndo`, `undoOrRedo`, `performUndoStep`). Only `insert` and `move` (which name `project.id`) and the `calendarBlocks` reload in `performUndoStep` are project-specific. A `note` opens as its own page (§4) and needs all the rest, so **the step that builds the note page starts by extracting these into one model shared by `ProjectPage` and `NotePage`** — built around a parent block, so every edit still goes through `BlockStore`'s undo capture (§5 invariant 7). Don't copy the actions into `NotePage`.

Settle first, with the author: whether opening a note from a project counts as leaving the page for undo (today the history is cleared when the project page is left), and whether undo may cross between the two pages.

There is a `TODO` at `contentSide` in `ProjectPage.swift`; remove it when this is done. Not before — it is not a reason to churn `ProjectPage` now.

### The "Claude Playground" project — the agent's sample data

The real on-disk database holds a project named **Claude Playground**. It exists so the agent has somewhere to put sample blocks for checking its own work in the running app. Every other project is the author's real data.

- **Put sample data here, and nowhere else.** When a step needs blocks to look at, add them to Claude Playground. Don't create other sample projects, and never add, edit or delete blocks in the author's own projects.
- **Where it lives:** `~/Library/Containers/com.rohan.Strata/Data/Library/Application Support/Strata/strata.sqlite` (the app is sandboxed). Until editing exists in the UI, write to it directly with a script.
- **Direct writes follow §5 like app code does.** Turn on `PRAGMA foreign_keys = ON`. Update `children` and `parent_id` together in one transaction. Use uppercase UUIDs, epoch-ms `updated_at`, and the `owner_id` from `settings`. Write `content`/`time` JSON in exactly the shape the Swift `Codable` types produce, and leave optional keys out rather than writing them as `null`.
- **Back up the database before writing** (`sqlite3 <db> ".backup <path>"`), into scratch space rather than the repo.
- **Leave test data in place.** Sample blocks added to Claude Playground to check the agent's work stay there as they are — don't delete them or revert the database afterwards. The author uses them to verify the agent's verification by eye. (The backup above is still taken before writing.)
- **Relaunch the app afterwards.** The sidebar reads projects once, when it appears, so it won't see rows written from outside while it's running.
- **Current contents:** the project-page wireframe's content blocks, in order: `header_2` "Research question", `text`, `note` "Sample size questions", three `todo`s (the first done), `header_2` "Method", `text`. Then the upcoming rail's calendar blocks, seeded for 2026-09-28 as "today": `event` "Supervisor meeting" (28 Sep 10:00–11:00), `task` "Email ethics office" (28 Sep 17:00), `cloud` "Writing time" (29 Sep 13:00–17:00), `event` "Lab seminar" (6 Oct 15:00–16:00), unplaced `task` "Ch. 1 draft" (2 Oct), `event` "Ethics review panel" (13 Oct 11:00–12:00), unplaced `task` "Full draft to supervisor" (23 Oct), `cloud` "Revision block" (11 Nov 08:00–18:00), then two untimed `event`s: "Read methods chapter" (28 Sep, 90 min) and "Draft figures" (1 Oct, 120 min). Details for the rail's scaled rows: Supervisor meeting has a `location`; Writing time has a `location` and `description`; Read methods chapter has a `description`. Three temporary blocks for checking the elapsed-time hatching, all on 28 Sep: `event` "Temp ended event" (01:00–02:00), `cloud` "Temp running cloud" (01:00–05:00), `event` "Temp running event" (02:40–03:40) — remove them once hatching is signed off. Two blocks left from checking the rail's "now" line across stacked blocks, both on 29 Sep: `event` "Temp 4h event" (17:00–21:00) and `event` "Temp 1h event" (17:30–18:30) side by side, so the line has to run across the 1h block's empty column while the 4h one is under way — that only shows while the clock is between 18:30 and 21:00 on 29 Sep. One `event` "Draft panel slides" (6 Oct 14:30–15:30, own colour mint), created through the create-item popup to check it — safe to delete. Two blocks left from checking notifications on 15 Oct, parent Claude Playground: `event` "Temp notification check event" (15 Oct 03:37–04:37) and placed `task` "Temp notification check task" (15 Oct 03:40) — safe to delete. One `cloud` "Test Cloud 1" (6 Oct 01:30–02:30), origin not recorded (written through the app, not by script) — safe to delete. Two empty `text` blocks, one of them presumably the old undo-check leftover — safe to delete. Nine blocks from checking the `Models/Schedule` refactor's rail on 3 Nov, all titled "Refactor check …": for 3 Nov, `event` "overnight" (2 Nov 22:00 – 3 Nov 05:00) and `cloud` "cloud" (04:00–07:00) side by side, an untimed `event` "untimed event" (60 min), an unplaced `task` "untimed task", `event` "meeting" (10:00–11:00) and placed `task` "task" (15:00); for 4 Nov, `event`s "A" (09:00–10:30) and "B" (10:00–11:00) side by side and "touching" (11:00–12:00) on its own row — safe to delete. The author's own to-do notes also sit in the page's content: `header_2` "Todos:" followed by three `todo`s (the "now" line over stacked blocks, time notches, images on the content side) — **not** the agent's; leave them. The blocks written through the app ("Draft panel slides", "Test Cloud 1") have a different JSON key order and `\/` escapes from the script-written ones; both read back the same. None have their own colour, and no task is done. Extend it as later steps need, and keep this list current.
