# Shift-Cmd-N: new project or area

Status: planned 2026-12-20, nothing built yet.

## What it is

Shift-Cmd-N opens one popup that creates a project or an area, with tabs like the calendar item popup's.

## Proposed

- **Shortcut**: works from anywhere, with no projects too; off while a dialog is open. Sits in the File menu under "New Item…" as "New Project or Area…".
- **Project tab**: today's New Project fields, unchanged. The popup always opens here. Creating a project opens its page, as today.
- **Area tab**: a name, and an "Inside" menu to nest it in another area. Starts on "None" (top level); Other projects isn't listed, since it holds no sub-areas. Creating an area closes the popup and stays where you were.
- **Switching tabs**: by click, or Cmd-1 and Cmd-2. The name typed so far is kept.
- **Unchanged**: the sidebar's "+ New" menu (New Project opens this popup, New Area still names in place), right-click New Area Inside, and "New area…" in the Area menus.

## Build order

1. The popup with its two tabs, Cmd-1 and Cmd-2 included.
2. Shift-Cmd-N and its File menu item.

## Not in this plan

Any other keyboard work: the menus and colour swatches inside dialogs, the calendar item popup, the sidebar, the month grid and the rail.

## Rules to update when built

- `agentDocs/CURRENT_STATUS.md`: the popup and the shortcut.
