# ✅ DONE

# Sidebar traversal: build steps

Behaviour is in `DESIGN.md`. One step at a time, each checked in the running app before the next.

## What the code does today

- `ProjectSidebar` is a `List(selection:)`. Project rows are selectable; area rows are `.selectionDisabled()`, so the list's own keyboard handling can't reach them.
- Setting the selection opens the project (`RootView`'s `onChange`, and `rowSelection` in calendar view). The highlight therefore needs its own state.
- `SidebarRows` already holds the visible rows in order, with collapsed branches left out.
- `ProjectStore.setCollapsed` saves one area at a time.

## Steps

### 1. Move the highlight (done 2026-12-20)

Found while building:
- `onKeyPress` on the `List` does get Tab, Shift-Tab (as `\u{19}`) and the arrows before the table.
- The list never lets Tab out by itself, even before this step, so returning `.ignored` isn't enough. `ProjectSidebar.leave` asks the window for the next or previous view instead.
- Text fields can't take focus while the app is in the background, so background key presses can't check the way in and out. That was checked with a temporary test hosting `RootView` in a window made to count as active.
- Not checked: macOS's Keyboard navigation setting turned on.

As planned:

- `SidebarRows`: next row, previous row, and the nearest visible row for a hidden one. Pure, with tests.
- `ProjectSidebar`: the highlighted row's id, whether the list has focus, and `onKeyPress` for Tab, Shift-Tab and the arrows. At the ends, Tab returns `.ignored`.
- `AreaRow` and `ProjectRow`: the border on the highlighted row, as a shared style. Scroll it into view.
- **Check first, before the rest of the step**: that `onKeyPress` on the `List` gets Tab and the arrows before the table underneath does, and which key Shift-Tab arrives as (`.tab` with Shift, or `\u{19}`). If the list keeps them, stop and agree another approach with the author.
- Also check: the way in and out from the project header, the blocks and the calendar, with macOS's Keyboard navigation setting off (the author's setup) and on. When off, Tab skips buttons, "+ New" included.

### 2. Enter (done 2026-12-20)

- Project view: a project goes through `onOpenProject`; an area through its existing toggle.
- Calendar view: `setShown` with the row's projects and `CalendarFilterState.showsAfterClick`, the same path as the checkbox.
- Show the area's checkbox while its row is highlighted.
- Ignored while an area is being named.

### 3. Open and close one area (done 2026-12-20)

- The highlight's state is in `SidebarHighlight` (`Core/Sidebar/`), pure and tested.
- The menu items are Open Area and Close Area in the View menu. The focused value is `areaActions`.
- SwiftUI's `keyboardShortcut` keeps the "=" and "-" bindings as tested below.

As planned:
- `App/Commands/AreaCommands.swift` (not `SidebarCommands`, which SwiftUI already has) and a focused value holding the actions, in the style of `NewItemCommands`.
- Cmd + and Cmd - on the highlighted row, moving the highlight when its row gets hidden.
- **Bind Cmd + as `"="`, not `"+"`.** On the author's ABC keyboard "+" is Shift and "=". A menu item bound to "+" is not triggered by Cmd and the "=" key at all, so one shortcut would never fire.

Tested 2026-12-20 with AppKit menu items and generated key events:

| Binding | Pressed | Result |
|---|---|---|
| `"="` with Cmd | Cmd and the = key | Fires |
| `"="` with Shift-Cmd | Shift-Cmd and the = key | Fires |
| `"-"` with Cmd, and with Shift-Cmd | The same keys | Both fire |
| `"+"` with Cmd | Cmd and the = key | Doesn't fire |

The menu will probably show "⌘=" rather than "⌘+". The number pad's + doesn't match these bindings. Recheck through SwiftUI's `keyboardShortcut` in this step.

### 4. Open and close every area (done 2026-12-20)

Menu items: Open All Areas and Close All Areas. Other projects is left out while empty, since it isn't in the sidebar then.

A menu item can stay enabled for a moment after its own press, until the next key or click. Harmless: pressing it again changes nothing. Items that become available do so at once.

- `ProjectStore+Areas`: a version of `setCollapsed` taking several areas in one transaction, which the single one calls. With tests, reload included.
- Shift-Cmd + and Shift-Cmd - in the same command file.

### 5. Finish (2026-12-20)

Passed, on throwaway data with a sub-area and an empty area: Tab, Shift-Tab, the arrows and Enter in both views. In the real app: clicking an area row and a project checkbox, and Tab carrying on from a clicked row.

Left for the author, since they need real input:
- The four Cmd shortcuts on the keyboard (checked so far through the menu and by matching generated key presses).
- Renaming an area, then Return and Tab in its name field.
- Dragging a project and an area.
- Tab with macOS's Keyboard navigation setting on. A simulated setting changed nothing, which may only mean the simulation had no effect.

`AreaCommands` is named in `CODING_STANDARDS.md`, under `App/Commands/`.

As planned:

- Full test run, then a pass through the whole `DESIGN.md` key table in both views with nested areas, closed areas, an empty area and Other projects.
- Check with macOS's Keyboard navigation setting on, and whether typing a letter in the sidebar still selects, and so opens, a project (the list's own type-to-select).
- Confirm mouse behaviour hasn't changed: clicking rows, dragging, renaming, checkboxes.
- Update the documents listed in `DESIGN.md`.
