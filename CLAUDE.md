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

**v2 — cloud sync + cross-device.** This is why `updated_at`, `deleted_at`, and a per-block IANA timezone name are stored from day one even though nothing reads them in v1. They are load-bearing for sync and cannot be reconstructed retroactively.

**v3 — AI features**, via the sidecar.

**Current position:** the v1 spec and schema are locked. The next step is project skeleton setup in Swift. Nothing beyond that has been designed.

---

## 4. v1 scope

### The eight block types

Sketch is deliberately **not** a ninth type — see the end of this section.

#### Calendar blocks — have a `time` blob, render on the calendar

**`event`** — a span.
- `time` placed: `{ start_date, start_time, end_date, end_time }`
- `time` unplaced: `{ start_date, duration }` (duration in minutes; unplaced means the time keys are absent)
- `content`: `title`, `color`, `description`, `location`

**`task`** — a point in time with a done state. Solves "a 1-minute phone call shouldn't have to be a 30-minute event". Renders as a **line**, not a block.
- `time` placed: `{ date, time }`
- `time` unplaced: `{ date }`
- `content`: `title`, `color`, `description`, `done`

**`cloud`** — a coloured background band for elastic life-areas: study, cooking, self-care. Events sit freely on top of it. The app **never arbitrates** — it shows you the tradeoff and you decide. Opens into a detail window like an event and can hold child notes.
- `time`: always placed, `{ start_date, start_time, end_date, end_time }`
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

Metadata timestamps (`updated_at`, `deleted_at`, `archived_at`) are epoch-millisecond `INTEGER`s. Calendar dates and times are zero-padded ISO strings inside the `time` blob, alongside a per-block IANA `timezone` name — stored in v1, used in v2.

`created_at` was deliberately dropped. It is not load-bearing.

### Indexes

One index, on `parent_id`. Tree walks — a project's children, a subtree for cascade or archive — are the hot query, and SQLite does not auto-index foreign key columns.

Deliberately omitted:
- **No index on `owner_id`.** A single constant value has zero selectivity. Add it in v2 when the column actually discriminates.
- **No index on date/time fields.** Day and week queries are overlap tests on instants reassembled from inside the blob, which a single-column index would not serve anyway. At solo scale these scan in well under a millisecond. Revisit with generated columns only if a real dataset ever feels slow.

### Invariants for anyone writing code against this

1. **`children` and `parent_id` are updated together, in one transaction.** `children` wins on ordering.
2. **Archive is never written down the tree.** Set the flag on the archived block only; resolve archived-ness by ancestor walk at read time.
3. **Soft-delete cascades the full subtree in code.** Hard deletes during tombstone reaping must run **depth-first**, or the foreign key will block you.
4. **Day and week fetches are overlap queries on both bounds** — `start < range_end AND end > range_start`. Never start-date equality; that silently drops multi-day spans.
5. **`PRAGMA foreign_keys = ON` on every connection.** SQLite defaults it off per-connection.
6. **Never persist a sketch.**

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
    deleted_at  INTEGER,                      -- epoch ms; NULL = live (soft-delete tombstone)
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

### The "Claude Playground" project — the agent's sample data

The real on-disk database holds a project named **Claude Playground**. It exists so the agent has somewhere to put sample blocks for checking its own work in the running app. Every other project is the author's real data.

- **Put sample data here, and nowhere else.** When a step needs blocks to look at, add them to Claude Playground. Don't create other sample projects, and never add, edit or delete blocks in the author's own projects.
- **Where it lives:** `~/Library/Containers/com.rohan.Strata/Data/Library/Application Support/Strata/strata.sqlite` (the app is sandboxed). Until editing exists in the UI, write to it directly with a script.
- **Direct writes follow §5 like app code does.** Turn on `PRAGMA foreign_keys = ON`. Update `children` and `parent_id` together in one transaction. Use uppercase UUIDs, epoch-ms `updated_at`, and the `owner_id` from `settings`. Write `content`/`time` JSON in exactly the shape the Swift `Codable` types produce, and leave optional keys out rather than writing them as `null`.
- **Back up the database before writing** (`sqlite3 <db> ".backup <path>"`), into scratch space rather than the repo.
- **Leave test data in place.** Sample blocks added to Claude Playground to check the agent's work stay there as they are — don't delete them or revert the database afterwards. The author uses them to verify the agent's verification by eye. (The backup above is still taken before writing.)
- **Relaunch the app afterwards.** The sidebar reads projects once, when it appears, so it won't see rows written from outside while it's running.
- **Current contents:** the project-page wireframe's content blocks, in order: `header_2` "Research question", `text`, `note` "Sample size questions", three `todo`s (the first done), `header_2` "Method", `text`. Then the upcoming rail's calendar blocks, seeded for 2026-09-28 as "today": `event` "Supervisor meeting" (28 Sep 10:00–11:00), `task` "Email ethics office" (28 Sep 17:00), `cloud` "Writing time" (29 Sep 13:00–17:00), `event` "Lab seminar" (6 Oct 15:00–16:00), unplaced `task` "Ch. 1 draft" (2 Oct), `event` "Ethics review panel" (13 Oct 11:00–12:00), unplaced `task` "Full draft to supervisor" (23 Oct), `cloud` "Revision block" (11 Nov 08:00–18:00), then two untimed `event`s: "Read methods chapter" (28 Sep, 90 min) and "Draft figures" (1 Oct, 120 min). Details for the rail's scaled rows: Supervisor meeting has a `location`; Writing time has a `location` and `description`; Read methods chapter has a `description`. Three temporary blocks for checking the elapsed-time hatching, all on 28 Sep: `event` "Temp ended event" (01:00–02:00), `cloud` "Temp running cloud" (01:00–05:00), `event` "Temp running event" (02:40–03:40) — remove them once hatching is signed off. Two blocks left from checking the rail's "now" line across stacked blocks, both on 29 Sep: `event` "Temp 4h event" (17:00–21:00) and `event` "Temp 1h event" (17:30–18:30) side by side, so the line has to run across the 1h block's empty column while the 4h one is under way — that only shows while the clock is between 18:30 and 21:00 on 29 Sep. None have their own colour, and no task is done. Extend it as later steps need, and keep this list current.
