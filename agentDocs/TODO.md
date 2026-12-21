# TODO Items

This file contains all features and items that are yet to be developed. All todo items may not make it into the build, all items may not be worded in the most descriptive way.

Each item is two things:
- Feature: One liner on what it is
- Description: (optional) details on the feature

Items are sorted in phase order. Within phases, items are maintained in priority order. Order to be decided and maintained by agent if not explicitly provided

## Bugs
Known bugs, whatever the phase. Ranked by severity, worst first: losing data, then failing silently, then looking wrong. Add every new bug found here.

1. Bug: Invalid text in a time field overwrites the time
    - Description: `ClockTimeField` saves each valid prefix as it is typed, so text that ends up invalid keeps the last prefix instead of going back to the original time. Editing a 17:00 task and typing "7pm" saves 07:00; "25:00" saves 02:00. Affects every item dialog. Remember the time when the field gains focus and restore it if the final text isn't a time, Create and Save included. Found in code review 2026-12-19, not reproduced in the app
2. Bug: Typing a start time after the end time moves the end hours later
    - Description: In the Cmd-N popover, with Ends at 15:00, typing 14:00 in Starts reads "1" as 01:00 first, then `CalendarItemDraft.moveStart` keeps that 14h length and the end becomes 04:00 the next day. The same happens when a start is cleared with Backspace and retyped. Move the end only once the start is committed, or keep the length from when the field gained focus. Add a test that types the start digit by digit. Found in code review 2026-12-19, not reproduced in the app
3. Bug: A new area's name can be lost on leaving the project page
    - Description: `AreaNameField` in the project header saves on Return or when focus leaves, but may not when the page itself goes away first (Cmd-N, or Calendar in the toolbar, while typing), so no area is created and the project doesn't move. Confirm in the app first, since it depends on SwiftUI's focus handling; if real, save from the field's `onDisappear` too. Found in code review 2026-12-19
4. Bug: A streak reel crashes the app when stepped above its first row
    - Description: In the streak popup (`StreakReel`), the up arrow and VoiceOver's adjust action call `spin(to: centeredRow - 1)` unchecked. At row 0 that asks for row -1, and `ReelRows.item(at: -1)` is `-1 % 8` = -1, an index out of range, so the app traps and the popup's input is lost. Reached by holding the up arrow for about 400 rows. Clamp the row in `spin(to:)` (or re-centre to the middle turn when idle) and make `item(at:)` safe for negative rows. Found in code review 2026-12-21, not reproduced in the app
5. Bug: Streaks that fail to load show an empty card that still allows creating
    - Description: `StreakCard` runs `store.load()` on appear; if it throws (one undecodable row fails them all), the alert says "Couldn't save that change" and the card shows no streaks. `canCreate` and the next `position` then come from the empty list, so a new streak clashes on position 0 and the total can pass 4. Give loading its own alert and keep `canCreate` false until a load succeeds. Found in code review 2026-12-21, not reproduced in the app
6. Bug: Marking a forgotten earlier day can lower a streak's count
    - Description: `StreakProgress.currentRun` always starts at the oldest mark, and after a break restarts only at the next mark after it, so marks before the break are dropped even when they start a valid run. At 3 a week with days 4 and 8 marked, the count is 2; marking day 0 too drops it to 1 (confirmed by running the rule). Not reachable until badges can be dropped on past days (`plans/STREAKS.md` steps 4 and 5). Settle with the author what a break restarts from, and add a test that an extra mark never lowers the count. Found in code review 2026-12-21
7. Bug: A streak reel can skip steps or pick a row it was only passing
    - Description: `StreakReel.spin(to:)` sets the target at once, but its own animated scroll is a non-idle phase, so `onScrollGeometryChange` calls `center(row)` for each row it passes and overwrites the target. Holding an arrow can then move backwards or lose presses, and Return mid-spin can save the icon or colour being passed. Pick from geometry only while the user scrolls or drags, not in `.animating`. Found in code review 2026-12-21, not reproduced in the app
8. Bug: Crowded Calendar preview
    - Description: Side-by-side blocks compress text to "..."
9. Bug: A weekly streak marked today shows today's weekday as its deadline
    - Description: At 1 day a week, the next mark is due exactly 7 days later, and `StreakProgress.dueText` formats it as "EEE" only, so on a Monday the list says "By Mon" beside today's tick. Say "By next Mon" or add the date when `nextDue` is a week away, and test it. Found in code review 2026-12-21
10. Bug: Month view style toggle gives no feedback on an empty month
    - Description: With no calendar blocks showing, Cmd-T (Show Colours / Show Pills) changes nothing visible, so there's no sign it worked or which view is on. Seen 2026-12-04. Settle together with how the colour view is toggled in the UI (Day overview item)

## Phase v0
Released 2026-11-18. Release notes: `docs/releaseNotes/v0.md`.

## Phase v1
1. Cleanup: Folders by feature
    - Description: Highest priority once the streaks feature is built (`plans/STREAKS.md`), not before. Give each existing feature its own top-level folder, as `Streaks/` has: Calendar, Projects, Sidebar, Reminders. Code they share stays in a core (blocks, dates, database, stores, undo) and shared UI (colours, styles, swatches). One feature at a time, as changes that only move files, tests included. Agree the exact folders with the author first, then update the layout rules in `agentDocs/CODING_STANDARDS.md` and the layout in `README.md`
1. Feature: Area page
    - Description: A page for an area: its projects as rows at the top, then its own notes, events, tasks and clouds, with a rail that also shows its projects' calendar blocks. Grouping projects in the sidebar, nesting included, is built. Settle the design with the author first
    - Plan: `plans/AREAS.md`
1. Feature: New indicator for colour view bars cut at the 08:00–22:00 window
    - Description: A bar in the month colour view that runs past 08:00 or 22:00 is cut square, left open on that side and hatched in its own colour (`MonthFillBand`). Since the elapsed-time hatching (`.elapsedHatch`) was added behind each day box, the two hatchings blur together. Replace the cut bar's hatching with a different indicator; settle its look with the author. Decide at the same time whether bars get a solid `.windowSurface` base under their tint, as pills did, so the day's hatching stops at their edges.
1. Feature: Crossing off days in the month view
    - Description: From the author's paper calendar: a cross on each day's box once that day is reviewed, which shows where in the month they are and makes sure every task and event on the past few days has been marked done, cancelled or postponed. Pairs with the elapsed-time hatching (`DayPassage`), which already shows how much of each day has passed. Settle with the author: what crosses a day off (by hand, or automatically once everything on it is resolved), how it looks, where it's stored, and whether "cancelled" and "postponed" become states on tasks and events.
1. Feature: Day overview popup for the month colour view
    - Description: The colour view (Cmd-T) counts what it can't draw (untimed items, items wholly outside 08:00–22:00) in a red badge by the day number, which does nothing yet. Planned: a "day overview" popup with a timeline that shows them. Also settle how the colour view is toggled in the UI, replacing Cmd-T
    - Hover details: the hover card for a block's details (`CalendarItemHoverCard`) was removed from the month view (2026-11-23) and the create-item preview (2026-11-25). Design its replacement together with the day overview, and settle with the author whether it opens on hover or on click
1. Feature: Toggle to show the next month's week in the month view
    - Description: The month grid shows only the weeks that hold a day of the month (since 2026-12-04, `MonthGrid`), so it runs 4 to 6 rows and drops the trailing week that's wholly in the next month. Add a toggle to show that week (or pad to a fixed 6 rows) again. Settle with the author: where the toggle lives (a dropdown, the View menu, or both) and whether it's remembered across launches. Later, not urgent
1. Feature: Redesign the create-item dialog and popover
    - Description: Both views of `CalendarItemDialog` — the centered dialog (rail's "+", editing an item) and the compact popover from double-clicking a day in the month view (`Presentation.anchored`: no labels on Location, Project and Notes, fields filling the row, "optional" and the span in a fixed slot after the time). The popover's layout was tuned by hand in its first pass (2026-12-05); the author wants to redesign both screens. Settle the look with the author first. Later, not urgent
1. Feature: "?" tooltips where the UI needs explaining
    - Description: A small "?" beside certain controls that shows a short explanation. Settle with the author which places need one, and whether it opens on hover or on click
1. Feature: Clouds in the month view
    - Description: Being rethought: untitled background, named only on hover
1. Feature: Title on a month bar that wraps into the next week
    - Description: `MonthItemPill` blanks the title when `continuesFromPrevious`, so the continued bar has none
1. Feature: Rework and rethink the project page
    - Description: Settle with the author what the page is for and what should change before designing anything. Do it before the notes page, which will share `ProjectPage`'s block editing
1. Feature: Notes page for note block
    - Description: A page to edit notes. `ProjectPage` currently owns the block-editing actions (`setText`, `toggleDone`, `changeType`, `split`, `insert`, `merge`, `deleteBlock`, `move`), the state behind them (`contentBlocks`, `editError`, `caretRequest`, `saveFlusher`, `releaseFocusToken`), and the undo flow (`pageUndo`, `undoOrRedo`, `performUndoStep`). Only `insert` and `move` (which name `project.id`) and the `calendarBlocks` reload in `performUndoStep` are project-specific. A `note` opens as its own page (§4) and needs all the rest, so **the step that builds the note page starts by extracting these into one model shared by `ProjectPage` and `NotePage`** — built around a parent block, so every edit still goes through `BlockStore`'s undo capture (§5 invariant 7). Don't copy the actions into `NotePage`. Settle first, with the author: whether opening a note from a project counts as leaving the page for undo (today the history is cleared when the project page is left), and whether undo may cross between the two pages. There is a `TODO` at `contentSide` in `ProjectPage.swift`; remove it when this is done. Not before — it is not a reason to churn `ProjectPage` now.

1. Feature: New calendar block (Unnamed)
    - Description: Something like an event, but where an event is meant for meetings and seminars, this is for things like hackathons: it spans several days without really occupying a whole block of the calendar, so it would be drawn as a line of colour alongside the length of the calendar rather than as a block
2. Feature: Archival 
    - Descripton: Archive is a derived cascade. `archived_at` is set only on the block you archive — any block, whether one event, one note, or a whole project. A block counts as archived if its own flag is set or any ancestor's is, computed by walking parents at read time. The flag is never written down the tree. Un-archiving is therefore one write, and children reappear except any that still carry their own flag. Archive hides, never deletes — it stays reversible. Archive is never written down the tree. Set the flag on the archived block only; resolve archived-ness by ancestor walk at read time.
2. Feature: Other calendar views (Week etc)
    - Modes: Fill and List, toggled per day-box. Fill renders events as coloured blocks, tasks as coloured lines, clouds as background bands. List renders a list. Mode is global and sticks across range switches.
    - Untimed strip: untimed events and untimed tasks have no Fill representation. They live in a strip at the top, as a list, in all views. The grid draws placed things; the strip holds unplaced things.
3. Feature: New text block (list)
    - Description: Numberes and bullet lists
3. Feature: Complete content block (note)
    - Description: Page for new note, link to note page, / command for new note
4. Cleanup: Month pill project lookups
    - Description: each pill calls `MonthCalendarView`'s `project(for:)` and `color(for:)`, and both scan `projects` linearly on every render. Build a `[UUID: ProjectContent]` once per body, or pass the project into `color`
4. Cleanup: Shared `Block.projectContent` accessor
    - Description: the `guard case let .project(content)? = …payload` step is repeated in `MonthCalendarView`, `CalendarItemDialog.chosenProjectContent`, `ProjectMenuField`, `ProjectRow` and `ProjectPage`. One accessor in `Models/Blocks/`
4. Cleanup: Rename `CalendarPreviewLayout`
    - Description: It now lays out both the create-item preview and the month colour view (`within:` a window), so "Preview" no longer fits. Something like `DayTimelineLayout`. Touches the preview, `MonthCalendarView`, the layout's tests and the docs; agree the name with the author first
4. Cleanup: Month view edits skip undo at the store
    - Description: `BlockStore` always records into the global journal, and `RootView` clears it after each month-view edit (`finishEditing`, `toggleTaskDone`). Every new calendar write must remember to clear it. Replace with a store-level way to not record (e.g. `undoable: false`) or a journal scoped to the page
5. Feature: Calendar view heatmap
6. Feature: Calendar block priorities

## Phase v2
1. Feature: Items deleted on another device vanish quietly
    - Description: Once synced, a view can show a block another device has already deleted; acting on it fails with `BlockStoreError.notFound`, which today shows "This item no longer exists" in an error alert. With sync, that isn't an error: refresh and drop the block instead, perhaps with a brief note. Settle with sync's design, including whether views watch the database so the window stays small. Covers every view, not only calendar blocks:
        - Month view: a failed tick already reloads the month, so the task drops after one alert
        - Project page content blocks: nothing reloads, so the block stays and the alert repeats on each try. Typing in a deleted block raises it again on every typing pause (`ProjectPage.setText` only ignores `notFound` for blocks already off the page)
2. Feature: Sketching
    - Description: a toggle for roughing out a day (pencil → marker). Purely temporary. Sketches are discarded or committed within a single sketch-mode session — there is no revisiting a sketch on a later day. Leaving sketch mode with uncommitted sketches requires a confirm; a refresh wipes them.
3. Feature: External calendar import/export
4. Feature: User defined tags

## Phase v3