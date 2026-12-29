# ✅ DONE

# Sidebar traversal: design

Status: built 2026-12-20. Some checks are left for the author (`BUILD_STEPS.md`, step 5). Build steps are in `BUILD_STEPS.md`.

## What it is

The sidebar can be used without the mouse: move between rows, open and close areas, open a project, and show or hide projects on the calendar.

## Keys

| Key | What it does |
|---|---|
| Tab, Down arrow | Move the highlight to the next row |
| Shift-Tab, Up arrow | Move the highlight to the previous row |
| Enter, project view | Open the project; on an area, open or close it |
| Enter, calendar view | Show or hide the project on the calendar; on an area, all its projects |
| Cmd + | Open the highlighted area |
| Cmd - | Close the highlighted area; on a project, close the area holding it |
| Shift-Cmd + | Open every area |
| Shift-Cmd - | Close every area |

## Settled with the author (2026-12-20)

- **Enter on an area in project view** opens or closes it until the area page exists, then opens that page.
- **Arrows match Tab.** They only move the highlight. Today they open each project they reach, even from the calendar; that goes away.
- **Cmd - on a project** closes the area holding it, and the highlight moves to that area's row.
- **Shift-Tab into the sidebar is the normal Shift-Tab.** It steps back one field at a time, reaching the sidebar from the first field on the page. The calendar's month grid takes no focus, so there it goes straight in. No jump from anywhere: Shift-Tab could then no longer go back a field or a block.
- **Typing a letter does nothing.** The macOS list would otherwise open the first project whose name starts with it, even from the calendar.

## Defaults chosen in this plan

Not asked about one by one; change any of them before building.

- **The highlight is separate from the open project.** Moving it opens nothing. The open project keeps its selected look, and the highlighted row gets a border in the tint colour, like a focused dialog field. The border shows only while the sidebar has keyboard focus, and not after a mouse click.
- **Only visible rows count.** Rows inside a closed area are skipped. If closing an area hides the highlighted row, the highlight moves to the nearest area still showing.
- **At the ends, Tab leaves.** Tab on the last row and Shift-Tab on the first row move focus out as usual, so Tab never gets stuck in the sidebar. In the calendar nothing else takes focus, so it goes round to the other end. The arrows stop at the ends.
- **Coming in**, the highlight starts on the row it was last on, else the open project, else the first row. Leaving by Tab from an end forgets the row, so coming back round doesn't land on the end just left. If that row is hidden, it starts on the nearest area showing.
- **Opening a project keeps focus in the sidebar**, so you can carry on to another.
- **Cmd + and Cmd -** work only while the sidebar has focus. An area's sub-areas keep their own open or closed state.
- **Shift-Cmd + and Shift-Cmd -** work from anywhere, and include sub-areas and Other projects.
- **All four are in the View menu**, greyed out when they have nothing to do and while a dialog is open.
- **Enter on an area in calendar view** acts like its checkbox: partly shown becomes fully shown. An empty area does nothing.
- **Enter, Cmd + and Cmd - need the border showing.** After a mouse click the highlight is hidden, so they do nothing until Tab or an arrow brings it back.
- **An area's checkbox also shows while its row is highlighted** in calendar view. It normally shows only on hover, which would hide what Enter did.
- **While an area is being named**, every key goes to the name field.

## Not in this plan

- Making the month grid, the rail, menus and colour swatches reachable by keyboard.
- Rename, delete, New Area Inside and reordering by keyboard.
- A shortcut for the Calendar | Project toggle. Without one, Enter in the calendar can't lead to a project page, so the mouse is still needed to switch to project view.

## Rules to update when built

- `agentDocs/CURRENT_STATUS.md`: the keys, the highlight and the menu items.
- `agentDocs/CODING_STANDARDS.md`: name the new command file in the `App/` list (needs the author's OK).
