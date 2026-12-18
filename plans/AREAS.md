# Areas

Status: in development (started 2026-12-19, ahead of the cut-bar indicator and crossing off days).

Built so far: the `area` type, the migration creating Other projects, and `ProjectStore` parenting projects under it (2026-12-19). `AreaContent` and `ProjectContent` live in `Models/Blocks/ContainerBlocks/`.

## What it is

Projects sit flat in the sidebar with nothing to group them. An area is an open-ended part of life (borrowed from PARA's Area) that holds projects; projects stay bounded, with an end. Like the categories of calendars in Apple or Google Calendar.

## Settled

Earlier (2026-11-18):
- Two levels only, area → project; projects never nest. The name is "Area".
- An area can't be deleted while it holds projects, like a folder.
- Unticking an area in the month view filter hides its projects too.
- Later, areas hold their own notes, clouds, events and tasks. An area's page lists its projects as rows at the top, then its own blocks. Its rail shows its own calendar blocks and every one of its projects', each in its own colour.

2026-12-19:
- **First version is folders only**: areas group projects in the sidebar and the month filter. The area page, an area's own blocks and its rail come later.
- **Storage**: a new `area` block type in the Container group. A project's `parent_id` is its area. Chosen over a settings mapping because it keeps membership in the block tree, which an agent walks the same way at every level, and an area's own blocks later are simply its children.
- **Other projects**: a constant area, created once by a migration, holding every project with no chosen area. Its id is stored in `settings` as `default_area`. Fixed name, can't be renamed or deleted, always listed last, hidden in the sidebar while empty. So every project has an area as its parent; no project has a `NULL` parent.
- **Area content**: name only (`title`). No colour or description.
- **Creating an area**: a New Area button in the sidebar, and "New area…" in the Area menu.
- **Managing an area**: right-click its sidebar row for Rename and Delete. Delete is blocked while it holds projects.
- **Putting a project in an area**: an Area menu in the New Project dialog, an Area menu in the project header, and dragging in the sidebar. All three list Other projects, so a project can be moved there while the group is hidden.
- **Sidebar**: each area collapses, projects indented under it. Collapsed state is remembered across launches.
- **Order**: projects in an area follow the area's `children`. Areas are top-level, so their order is a settings key. Both are draggable in this version. The agent is not meant to reorder the sidebar, so order living in settings costs it nothing.
- **Month filter**: each area has a checkbox that ticks or unticks all its projects; each project can still be ticked on its own. The area's tick is derived from its projects (all, none, some), not stored.
- **Settings keys**: `default_area`, the area order, and the collapsed groups. Hidden projects stay in `calendar_hidden_projects`.

## Rules to update when built

- `CLAUDE.md` Groups: projects are no longer the only blocks with a `NULL` parent; areas are top-level containers and a project's parent is always an area.
- `agentDocs/BLOCK_SPECIFICS.md`: add `area` under Container; update the parenting rules.
- `agentDocs/DATABASE_DESIGN.md`: the new settings keys and the migration that creates Other projects.

## Open

- v2 sync: each device's migration would create its own Other projects with a different id. Settle with sync (for example a fixed, well-known id), alongside `owner_id`.
- Later, settle with the author: turning Run Club and Strata To-Dos into areas once, or a lasting "Convert to area" action.
