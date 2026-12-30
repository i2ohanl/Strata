## Code layout and naming conventions

Settled in the readability pass (2026-10). Follow them when adding or changing code, and don't let files drift back.

**Folders** (under `Strata/Strata/`; the Xcode target uses synchronized folders, so a file placed in a folder is in the target — no project edits):
- `App/` — entry point, root view and app-level wiring (`StrataApp`, `RootView`, `RunEnvironment`), and the view-state enums `RootView` holds (`MainMode`, `MonthViewStyle`). `App/Commands/` is the menu commands (`AreaCommands`, `MonthViewCommands`, `NewItemCommands`, `UndoCommands`) and the focused values behind New Item and New Project or Area; a focused value that belongs to a feature view sits in that view's folder.
- `Core/` — the canvas: everything the app needs to be a complete calendar and organiser. Its layout is below. Within a folder, logic with no SwiftUI or GRDB in it stays in its own files, beside the views that use it.
- `Features/` — what plugs into the canvas: one folder per self-contained feature (`Reminders/`, `Streaks/`), holding everything only that feature uses. If the app would still be complete without it, it's a feature; otherwise it's core. `Features/Reminders/` splits into `Planning/` (the pure logic that decides what to send and when), `Notifications/` (the scheduler, the sync that watches the `blocks` table, and the wrappers around `UNUserNotificationCenter`) and `Store/` (the query behind them).
- `Core/UICatalog/` — views, styles and extensions used across features, split into `Color/` (the three-tier colour system and the colour helpers), `Swatches/` (the palette-picking views), `DialogForm/` (what the create and edit dialogs are built from: the band, labelled fields, tabs, footer, and the keyboard handling) and `Styles/` (button and field styling, and drawn patterns such as `Hatching`).
- `Core/CalendarView/` — `CalendarPane` at its top puts the month view and the item popover together. `DayLayout/` is what the month view, item dialog and rail share: the logic (`BlockOnDay`, `CalendarPreviewLayout`, `RailScale`) and the rail's row view (`UpcomingRow`). `MonthView/` has the shared frame (`MonthCalendarView`), the month's own logic, the pill view (`MonthPillStack`) and the colour view (`MonthFillBands`), with the day overview in `DayOverview/`. `ItemDialog/` has the draft, the form the item dialog and the month's popover share, and the popover (`NewItemPopover`) at its top, and the dialog with its timeline in `TimelineDialog/`.
- `Core/Blocks/` — `BlockEditor/` is the block list and everything for editing in it. `ContainerBlocks/Projects/` has the project page (`Page/`), the New Project dialog (`Dialog/`) and the rail with its own logic (`UpcomingRail/`); `ContainerBlocks/Areas/` has the area menu's rows and the name field.
- `Core/Sidebar/` — the sidebar, its keyboard handling and its logic (`SidebarRows`, `SidebarHighlight`) at the top, and the area and project rows with their parts in `Rows/`.
- A view whose subviews are too large to share its file gets a folder named after it (`Core/Blocks/ContainerBlocks/Projects/UpcomingRail/`), holding the view and those subviews.
- **Folders are split again by how the files are used**, so no folder holds more than about ten files. `Core/Foundation/` → `BlockTypes/` (`CalendarBlocks/`, `ContainerBlocks/`, `ContentBlocks/`: one file per type's content and time), `Time/`, `Text/`, `ColorPalette/`, `Database/` (connection, record, settings, subtree delete), `Stores/` (`BlockStore`, `ProjectStore` and the values they take or return), `Undo/` (journal and capture). `Core/Blocks/BlockEditor/` → `Rows/` (the row and gutter), `Editing/` (text field, caret, focus, save flushing, where the caret goes after an undo), `SlashMenu/`; `BlockList` and `ContentBlockView` (which draws each content block type) sit at the top. Put a new file in the folder whose purpose it serves; add a folder only when a group has no home.
- **New features get their own folder**, decided 2026-12-21: everything only that feature uses (logic, store, views) sits together in a folder named after it in `Features/` (at the top level until 2026-12-25), split by purpose inside. `Features/Streaks/` was the first: `Rule/`, `Store/`, `BadgeCatalog/`, `Card/`, `Form/`, `Badges/`. Code that several features share stays in the folders above.
- **Tests** mirror the same sub-folders (`StrataTests/Core/Foundation/Stores/BlockStoreTests.swift`); `Support/` stays flat.

**Core layout**, settled 2026-12-25:

```
Core/
  Foundation/          block types, dates, palette, database, stores, undo
  UICatalog/           colours, styles, swatches
  CalendarView/
    DayLayout/         placing and drawing blocks in a day, shared by the month view, item dialog and rail
    MonthView/
    WeekView/          when it is built
    ItemDialog/        create and edit events, tasks and clouds
  Blocks/
    ContainerBlocks/
      Projects/        project page, project dialog, upcoming rail
      Areas/           area menus and name field, later the area page
    BlockEditor/       text, headings, to-dos, notes
  Sidebar/
```

- `Foundation/` has no views and uses nothing else in `Core/`. `UICatalog/` and `BlockEditor/` build on it, and the screens build on those.
- `Features/` may use anything in `Core/`. `Core/` refers to a feature only at small hooks: the streak card in the sidebar, the badges in the month's day cell, the streaks migration in `AppDatabase`.
- `Blocks/` is for blocks you open or write in. Events, tasks and clouds have their screens in `CalendarView/`; every type's stored shape is in `Foundation/BlockTypes/`.

**One primary type per file.** The file is named after the type (`BlockGutter.swift` holds `BlockGutter`). An extension is named `Type+Purpose.swift` (`View+SlashMenuHost.swift`).
- A type nested inside another stays with it (`RailDayRows.Row`, `RailDayRows.OverlapGroup`, `OverlapGroupRow.Placed`).
- **A type used by only one other file goes in that file**, as `private`, below the type that uses it (settled 2026-12-30). This covers views, and logic with no tests of its own. It applies when both files are in the same folder and the merged file stays within roughly 300 lines; if not everything fits, merge the smallest first.
- Logic that tests use directly keeps its own file, since tests can't see a `private` type.
- When a second file needs the type, move it back out to its own file, or its family's, and drop `private`.
- **Small shared pieces that make up one thing**, such as a dialog's fields or its keyboard handling, share a file named after that thing (`DialogFocus.swift`), within roughly 300 lines (settled 2026-12-31). They stay internal. A piece that is useful on its own elsewhere keeps its own file.
- Before creating a file for a new view or helper, check whether only one file will use it.
- A closely related family of plain value types may share a file only when they're meaningless apart (`BlockType.swift`).
- Don't add an unrelated type to an existing file because it's convenient.

**Size.** Treat roughly 300 lines as the signal to look for a split: move the largest subviews or helpers into their own files, even if only one file uses them. Long existing files (`BlockTextField`, `BlockStore`, `ProjectPage`) are accepted as they are; don't churn them without a reason.

**Names say what a thing is, not just where it sits.**
- Avoid vague defaults (`ContentView`, `Utils`, `Helpers`, `Manager`) and don't overload "Content": `EventContent`, `TodoContent` and the like are a block's `content` blob, `ContentBlockView` draws a content block, `ProjectBlocksPane` is a project's block list.
- Keep data and UI distinct in the name: `RailTimelineGroups` is the data, `UpcomingRail` the view.
- Name a type for everything it does (`FocusedFieldCaret` both reads and places the caret), not a half of it.

**Tests** mirror source: one suite per file, the file named after the type under test (`ClockTimeTests.swift`). Helpers shared between suites go in `StrataTests/Support/` as internal functions, not `private` in one suite's file. Don't leave Xcode template files behind.

**Access levels.** Default to `private`; widen to internal only when another file needs it. A type moved to its own file loses `private` by necessity, and one merged into its only user's file gains it. Keep its own helpers private.

**Moving and renaming files.** Use plain `mv`, never `git mv` (it stages). Update every reference, including comments and file header comments, then build and run the tests; a layout change must not change behaviour. If a rename is a naming choice and not obvious, ask first.

**New dialogs and views match the existing app.** Wireframes give layout, fields and behaviour, not visual style. Draw everything in the app's own vocabulary, taking `ProjectDialog` and `TimelineItemDialog` as the reference: a thick-material rounded card, the new item as a full-colour band with its title typed on it (`DialogBandTitle`), plain-text fields under a small label with a blue box only on the focused one (`DialogFormField`, `dialogFieldFocus`), colours picked in the `PalettePicker` pop-out (`DialogColorField`), and `DialogTypeTabs` and `DialogFooter`. Everything in a dialog can be reached by Tab, which never leaves it (`dialogFocus`, `dialogKeyStop`). Reuse the shared pieces in `Core/UICatalog/DialogForm/` rather than restyling them. Before calling UI work done, launch the app and screenshot the real screen.

**Minimal comments.**
There should be no comment slop. Code and it's responsibilities should be readable by their names, not be multi-line comments. Comments in this project are restricted to 1 or 2 lines at maximum, and ONLY USED when something cannot be explicitly understood from names.

### Interface colour and opacity: the three tiers for views
---

**Dark mode only.** The app is for one person who only uses dark mode, decided 2026-10-15. Light mode is out of scope: don't design for it, check it, or add `colorScheme` branches or light variants. Literal-looking choices such as white borders and highlights are fine. Verify and screenshot UI in dark.

Settled 2026-10-15, so that a later visual overhaul means editing a few definitions, not every view. **No view contains a literal interface colour (`.red`, `.black`) or a bare opacity number (`0.25`).** The three tiers live in `Core/UICatalog/Color/`, and each file's header comment repeats its own usage rules:

1. **Colours** — `Color+Base.swift`. Opaque colours only, named for what they represent (`.danger`, `.draftBorder`, `.onDarkFill`), plus the shade bases (`.shadeDark`, `.shadeLight`, `.shadeNeutral`) that tier three builds on. **Never any opacity.** Views don't use the shade bases bare.
2. **Strengths** — `Strength.swift`. Named opacity levels with no colour, ordered quiet to loud: `trace` 0.04 (added 2026-11-12 for the sidebar row hover), `faint` 0.08, `subtle` 0.15, `soft` 0.25, `medium` 0.5, `firm` 0.65, `strong` 0.8. Write `.opacity(.soft)`, never `.opacity(0.25)`. `nil` means fully opaque (`.opacity(isHovered ? .strong : nil)`). The scale is deliberately short: a value between two levels snaps to the nearer one; add a level only when something really can't live on the scale.
3. **Combinations** — `Color+Pairings.swift`. A fixed, shared pairing of one tier-one colour and one strength, named for the job it does (`.scrim`, `.dropShadow`, `.outline`, `.fieldBorder`, `.fieldFill`, `.insetPanel`, `.hoverHighlight`, `.pressShade`, `.onLightFill`).

**Which to reach for, in order:**
- Drawing the interface around the content (dialogs, fields, buttons, borders, shadows)? Use a **tier-three** combination. If none fits and the pairing is shared, add one there, built only from a colour and a strength, with a comment saying what it represents.
- A strength on a colour that varies, such as a project's or a block's? Use **tier two** in the view: `color.opacity(.soft)`. There is no combination to name.
- Need the bare colour, and no role says what it is? Add a **tier-one** role, named for its meaning, with a comment.
- Don't tune a combination for one view (`.scrim.opacity(0.6)`); if a view really needs different, that is a second combination.
- **Out of scope for the tiers:** the project palette and anything derived from a block's own colour (`Color(stored:)`, `Block.ownColor`, `Color.neutralDefault`) — that is the user's data, not interface colour — and system styles that already adapt (`.primary`, `.secondary`, `.tint`, `.quaternary`, materials). A `1` or `0` that means shown or hidden (`BlockRow`'s visibility) is not a strength.
- Spacing and type sizes are still literals. The same layering is planned for them only when the design overhaul is close.

### Corner radius
---

Settled 2026-12-24. Boxes the size of a row or button, or larger (rows, buttons, cards, highlights), use the shared 10 pt shape, `RoundedRectangle.standardBox` (`Core/UICatalog/Styles/`), never a literal radius. Smaller marks, such as checkboxes and project colour bars, keep their own smaller radius.

Some older views still use a literal 6 (the streak form's fields, the month header's buttons, icon buttons). Move them over when working on them, and check them on screen.
