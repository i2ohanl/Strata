# Block Specifics

This file is for specific details on each block, divided by the group the belong to. The latest added block will be on top of it's group always. The agent is responsible for maintaining this order. The file also contains rules applicable to blocks at the end.

#### Calendar blocks — have a `time` blob, render on the calendar

1. **`event`** — a span.
- `time` placed: `{ start_date, start_time, end_date, end_time, timezone }`
- `time` unplaced: `{ start_date, duration }` (duration in minutes; unplaced means the time keys are absent, and so is `timezone`)
- `content`: `title`, `color`, `description`, `location`

2. **`task`** — a point in time with a done state. Solves "a 1-minute phone call shouldn't have to be a 30-minute event". Renders as a **line**, not a block.
- `time` placed: `{ date, time, timezone }`
- `time` unplaced: `{ date }`
- `content`: `title`, `color`, `description`, `done`

3. **`cloud`** — a coloured background band for elastic life-areas: study, cooking, self-care. Events sit freely on top of it. The app **never arbitrates** — it shows you the tradeoff and you decide. Opens into a detail window like an event and can hold child notes.
- `time`: always placed, `{ start_date, start_time, end_date, end_time, timezone }`
- `content`: `title`, `color`, `description`, `location`

#### Content blocks — no `time`, live inside a parent's tree

1. **`note`** — an openable page. Contains only content blocks: `text`, `header_2`, `todo`, and other `note`s (recursive). **Cannot contain calendar blocks.**
- `content`: `title`

2. **`todo`** — a single checklist line. Has no date; if it needs one it should become a `task` (conversion is deferred).
- `content`: `text`, `done`

3. **`text`** — a run of writing. Plain string in v1; rich text is deferred and accepted as a small future migration.
- `content`: `text`

4. **`header_2`** — a second-level heading. Same shape as `text`, but a standalone type so the two can diverge independently. Lives wherever `text` can.
- `content`: `text`

#### Container

1. **`area`** — an open-ended part of life that groups projects in the sidebar: "University", "Health". For now it holds only areas and projects; its own page, notes and calendar blocks come later.
- `content`: `title`
- **Other projects** is a constant area, created by a migration, its id in `settings.default_area`. It holds every project with no chosen area, can't be renamed, moved or deleted, and holds no sub-areas.

2. **`project`** — a bounded, nameable thing with an end: "course XYZ homework", "someone's birthday". Explicitly **not** open-ended — that is an area, or a cloud for time set aside on the calendar. An openable page whose body is its child tree; can contain any block type except `area` and `project`.
- `content`: `title`, `color`, `description`

---

### Rules and derived behaviour for blocks

**Parenting is containment.** Single parent via `parent_id`, cascading on delete and archive.
- Events, tasks and clouds: `parent_id` is always their project. This knowingly **fuses containment with project-membership** for events. The later multi-project migration untangles it into a link table.
- Projects: parent is always an area (Other projects when none was chosen). Projects never nest.
- Areas: parent is another area, to any depth, or `NULL` at the top level. Only top-level areas have a `NULL` parent. An area can't go inside itself or anything under it.
- An area's `children` lists its sub-areas first, then its projects.
- `note` / `todo` / `text` / `header_2`: parent is the containing note, project, event or cloud.

**Project membership (v1):** a single project, expressed via `parent_id`. **No link table in v1.** Deleting or archiving a project cascades to its events. An area is the exception: it can't be deleted while it holds anything.

**Colour is derived:** displayed colour = the block's own `color` if set → else the project's colour → else a neutral default. An own colour is stored only when one is picked for that block, clouds included (decided 2026-12-29); otherwise it follows its project. Clouds saved before then keep the colour that was stored for them.

**Overlap:** only **clouds** forbid same-type overlap — no two clouds may overlap. Events, tasks, and every cross-type combination stack freely and render side by side. The overlap check runs only when creating or moving a cloud. At single-user scale, loading the day's clouds and comparing in code is fine; no index is needed.

**Time storage:** all time fields live inside the `time` JSON blob, with date and time as **separate keys** — not fused timestamps. Unplaced means the key is absent. Chosen over split columns for v1; migrating to real columns later is acceptable if it ever bites. At this scale there is no query-performance concern.