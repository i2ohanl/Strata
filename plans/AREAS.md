# Areas

Status: the folders version, nesting included, is built (2026-12-19 to 2026-12-20). The area page is still to come.

Built so far: the `area` type, the migration creating Other projects, and `ProjectStore` parenting projects under it (2026-12-19). `AreaContent` and `ProjectContent` live in `Core/Foundation/BlockTypes/ContainerBlocks/`. Sidebar step done the same day: area rows, collapse, "+ New" menu, inline naming, right-click Rename/Delete.

Sidebar drag done the same day (`SidebarRows` in `Core/Sidebar/`, `moveProject` and `moveArea` in `ProjectStore+Areas.swift`).

Area menus in the New Project dialog and project header done the same day (`AreaMenuField`, `ProjectAreaMenu`, `AreaChoice`).

Month filter checkbox done the same day (`CalendarFilterCheckbox`, `CalendarFilterState`).

Nested areas, store step done the same day (`createArea(in:)`, `moveArea(into:at:)`, depth-first `sidebarOrder` in `ProjectStore+Areas.swift`). Sidebar step done the same day (indented rows, New Area Inside, the checkbox covering a branch). Dragging areas into and out of each other done the same day (`SidebarRows.areaMove`). Area menus indented 2026-12-20 (`AreaMenuEntry`), which finishes nested areas. The rule documents were updated the same day.

## What it is

Projects sit flat in the sidebar with nothing to group them. An area is an open-ended part of life (borrowed from PARA's Area) that holds projects; projects stay bounded, with an end. Like the categories of calendars in Apple or Google Calendar.

## Settled

Earlier (2026-11-18):
- Projects never nest. The name is "Area". ("Two levels only, area → project" was dropped 2026-12-19: areas nest.)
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
- **Area menu details** (settled 2026-12-19): in the header it is small grey text above the project name. "New area…" turns the menu into a name field in place. In the dialog a new area is saved only together with the project; in the header, Return creates it and moves the project in.
- **Sidebar**: each area collapses, projects indented under it. Collapsed state is remembered across launches.
- **Order**: projects in an area follow the area's `children`. Areas are top-level, so their order is a settings key. Both are draggable in this version. The agent is not meant to reorder the sidebar, so order living in settings costs it nothing.
- **Month filter**: each area has a checkbox that ticks or unticks all its projects; each project can still be ticked on its own. The area's tick is derived from its projects (all, none, some), not stored. Partly ticked shows a dash, and clicking it ticks them all. An empty area has no checkbox. The checkbox shows only while its row is hovered (revised the same day: two kinds of checkbox in one column were hard to tell apart; an eye icon was tried and rejected).
- **Sidebar look** (revised 2026-12-19, replacing native section headers): an area is a row laid out like a project row, with a disclosure chevron where the colour bar goes. Its projects are indented so their colour bars sit under the area's name. Clicking anywhere on the row toggles it; later, once the area page exists, the click may open the page and only the chevron toggle. Enter on an area in project view then opens the page too (`plans/Sidebar traversal/DESIGN.md`).
- **Naming**: inline in the sidebar. New Area adds a header whose name is ready to type; Rename makes the name editable in place. Return saves, Escape cancels; a blank name isn't saved.
- **Buttons**: the sidebar's bottom button becomes a "+" menu with New Project and New Area.
- **Deleting an empty area** asks for confirmation first, like deleting a project.
- **Dragging in the sidebar** (settled 2026-12-19, built before the Area menus): a dropped row lands between rows, never on one. A project joins the area whose rows are just above where it's dropped; dropped just below a collapsed area's row, it becomes that area's last project and the area opens. An area drags as one block with its projects; dropped inside another area's projects, it snaps to just after that area. Other projects can't be dragged and stays last. Moves aren't undoable, like other project-level changes.
- **Settings keys**: `default_area`, the area order, and the collapsed groups. Hidden projects stay in `calendar_hidden_projects`.

Nested areas (2026-12-19):
- **Depth**: areas nest to any depth. It fits "blocks contain blocks" and needs no rules about which area can move where.
- **Mixing**: an area can hold sub-areas and projects side by side. Its sub-areas are always listed first, then its own projects.
- **New areas**: "+ New" and the Area menu's "New area…" create at the top level. Right-clicking an area adds "New Area Inside", which names the new one in place under it.
- **Dragging an area**: dropped just below an open area's row, it goes inside as the first sub-area. Dropped below a collapsed area or a project, it goes after that area (for a project, the one holding it), at the same level. So collapsed areas still reorder without nesting by accident. To land after an open area whose last row belongs to a sub-area, collapse it first.
- **Dragging a project** keeps today's rule: it joins the area of the row just above. Below an area's own row it becomes the first of that area's projects, so it shows after the sub-areas. A row dropped back in its own place follows the same rules, so one sitting just below a sub-area joins it; the list can't tell that drop from a real one, and refusing it would make the area just above unreachable.
- **Deleting an area** is blocked while it holds anything, sub-areas included.
- **Month filter**: an area's checkbox covers every project under it, at any depth; the dash means only some are shown.
- **Area menus** list every area, with sub-areas indented under their parent.
- **Storage**: a sub-area's `parent_id` is the area holding it, and that area's `children` holds its sub-areas first, then its projects. A top-level area's parent stays `NULL` and its order stays in `sidebar_area_order`, which lists only top-level areas. No migration.
- **Other projects** holds no sub-areas. An area dropped among its projects becomes the last of the user's top-level areas.
- **Build order**: store, then sidebar (indented rows, collapsing a branch, New Area Inside, the checkbox), then dragging, then the Area menus.

## Rules to update when built (done 2026-12-20)

- `CLAUDE.md` Groups: projects are no longer the only blocks with a `NULL` parent; an area's parent is `NULL` or another area, and a project's parent is always an area.
- `agentDocs/BLOCK_SPECIFICS.md`: add `area` under Container; update the parenting rules.
- `agentDocs/DATABASE_DESIGN.md`: the new settings keys and the migration that creates Other projects.

## Open

- v2 sync: each device's migration would create its own Other projects with a different id. Settle with sync (for example a fixed, well-known id), alongside `owner_id`.
- Later, settle with the author: turning Run Club and Strata To-Dos into areas once, or a lasting "Convert to area" action.
