# TODO Items

This file contains all features and items that are yet to be developed. All todo items may not make it into the build, all items may not be worded in the most descriptive way.

Each item is two things:
- Feature: One liner on what it is
- Description: (optional) details on the feature

Items are sorted in phase order. Within phases, items are maintained in priority order. Order to be decided and maintained by agent if not explicitly provided

## Bugs
Known bugs, whatever the phase. Ranked by severity, worst first: losing data, then failing silently, then looking wrong. Add every new bug found here.

1. Bug: Collapsing an area drops a half-typed name inside it
    - Description: While naming or renaming a sub-area in the sidebar, collapsing the area around it before pressing Return loses what was typed. `AreaNameField` saves when it disappears, but that save doesn't happen when the list removes the row on collapse. Found 2026-12-28 by driving the sidebar from a test, not by hand in the app
2. Bug: Streaks that fail to load show an empty card that still allows creating
    - Description: `StreakCard` runs `store.load()` on appear; if it throws (one undecodable row fails them all), the alert says "Couldn't save that change" and the card shows no streaks. `canCreate` and the next `position` then come from the empty list, so a new streak clashes on position 0 and the total can pass 4. Give loading its own alert and keep `canCreate` false until a load succeeds. Found in code review 2026-12-21, not reproduced in the app
3. Bug: A streak reel can skip steps or pick a row it was only passing
    - Description: `StreakReel.spin(to:)` sets the target at once, but its own animated scroll is a non-idle phase, so `onScrollGeometryChange` calls `center(row)` for each row it passes and overwrites the target. Holding an arrow can then move backwards or lose presses, and Return mid-spin can save the icon or colour being passed. Pick from geometry only while the user scrolls or drags, not in `.animating`. Found in code review 2026-12-21, not reproduced in the app
4. Bug: Crowded Calendar preview
    - Description: Side-by-side blocks compress text to "..."
5. Bug: A weekly streak marked today shows today's weekday as its deadline
    - Description: At 1 day a week, the next mark is due exactly 7 days later, and `StreakProgress.dueText` formats it as "EEE" only, so on a Monday the list says "By Mon" beside today's tick. Say "By next Mon" or add the date when `nextDue` is a week away, and test it. Found in code review 2026-12-21
6. Bug: Month view style toggle gives no feedback on an empty month
    - Description: With no calendar blocks showing, Cmd-T (Show Colours / Show Pills) changes nothing visible, so there's no sign it worked or which view is on. Seen 2026-12-04. Settle together with how the colour view is toggled in the UI (Day overview item)

## Phase v0
Released 2026-11-18. Release notes: `docs/releaseNotes/v0.md`.

## Phase v1
1. Cleanup: Merge small single-use files into their parent's file
    - Description: The one-type-per-file rule has left many tiny files (on 2026-12-30, 147 of the app's 245 Swift files were 40 lines or shorter). A component used by only one other component always goes in that component's file, `private` where possible; it moves out only when a second file uses it. The aim is fewer files, with no change in behaviour
        - **First, revisit the rule with the author**: "One primary type per file" in `CODING_STANDARDS.md`, and what there conflicts with merging: one file per subview for views with several subviews, and splitting at roughly 300 lines. Settle whether the new rule covers only views or logic types too, then update the standards before merging anything
        - Then merge one folder at a time, so each step is easy to review
1. Feature: New indicator for colour view bars cut at the 08:00–22:00 window
    - Description: A bar in the month colour view that runs past 08:00 or 22:00 is cut square, left open on that side and hatched in its own colour (`MonthFillBand`). Since the elapsed-time hatching (`.elapsedHatch`) was added behind each day box, the two hatchings blur together. Replace the cut bar's hatching with a different indicator; settle its look with the author. Decide at the same time whether bars get a solid `.windowSurface` base under their tint, as pills did, so the day's hatching stops at their edges.
1. Feature: Crossing off days in the month view
    - Description: From the author's paper calendar: a cross on each day's box once that day is reviewed, which shows where in the month they are and makes sure every task and event on the past few days has been marked done, cancelled or postponed. Pairs with the elapsed-time hatching (`DayPassage`), which already shows how much of each day has passed. Settle with the author: what crosses a day off (by hand, or automatically once everything on it is resolved), how it looks, where it's stored, and whether "cancelled" and "postponed" become states on tasks and events.
1. Feature: Finish the day overview
    - Description: The popover itself is built (Cmd-hover on a day). Two parts are left, each to settle with the author first:
        - How the colour view is toggled in the UI, replacing Cmd-T
        - Opening the overview from the keyboard. No day in the month can be highlighted by keyboard yet
    - Plan: `plans/DAY_OVERVIEW.md`
1. Feature: Streaks in the day overview
    - Description: An idea to explore, not decided: show the day's streaks in the overview in some form, if it works. Settle with the author: which streaks show (only those marked that day, or also ones due), what they look like, and whether a day with only streaks still gets the small "Nothing planned" popover. The overview is in `Core/` and streaks are a feature, so it should be one small hook, like the badges in the month's day cell
    - Plan: `plans/DAY_OVERVIEW.md`
1. Feature: Toggle to show the next month's week in the month view
    - Description: The month grid shows only the weeks that hold a day of the month (since 2026-12-04, `MonthGrid`), so it runs 4 to 6 rows and drops the trailing week that's wholly in the next month. Add a toggle to show that week (or pad to a fixed 6 rows) again. Settle with the author: where the toggle lives (a dropdown, the View menu, or both) and whether it's remembered across launches. Later, not urgent
1. Feature: "?" tooltips where the UI needs explaining
    - Description: A small "?" beside certain controls that shows a short explanation. Settle with the author which places need one, and whether it opens on hover or on click
1. Feature: Clouds in the month view
    - Description: Being rethought: untitled background, named only on hover
1. Feature: Title on a month bar that wraps into the next week
    - Description: `MonthItemPill` blanks the title when `continuesFromPrevious`, so the continued bar has none
1. Feature: Rework and rethink the project page
    - Description: Settle with the author what the page is for and what should change before designing anything. Do it before the notes page, which will share `ProjectPage`'s block editing
1. Feature: Notes page for note block
    - Description: A page to edit notes. `ProjectPage` currently owns the block-editing actions (`setText`, `toggleDone`, `changeType`, `split`, `insert`, `merge`, `deleteBlock`, `move`), the state behind them (`contentBlocks`, `editError`, `caretRequest`, `saveFlusher`, `releaseFocusToken`), and the undo flow (`pageUndo`, `undoOrRedo`, `performUndoStep`). Only `insert` and `move` (which name `project.id`) and the `calendarBlocks` reload in `performUndoStep` are project-specific. A `note` opens as its own page (`BLOCK_SPECIFICS.md`) and needs all the rest, so **the step that builds the note page starts by extracting these into one model shared by `ProjectPage` and `NotePage`** — built around a parent block, so every edit still goes through `BlockStore`'s undo capture (`DATABASE_DESIGN.md` invariant 7). Don't copy the actions into `NotePage`. Settle first, with the author: whether opening a note from a project counts as leaving the page for undo (today the history is cleared when the project page is left), and whether undo may cross between the two pages. There is a `TODO` at `contentSide` in `ProjectPage.swift`; remove it when this is done. Not before — it is not a reason to churn `ProjectPage` now.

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
    - Description: the `guard case let .project(content)? = …payload` step is repeated in `MonthCalendarView`, `ItemProjects`, `ProjectRow` and `ProjectPage`. One accessor in `Core/Foundation/BlockTypes/`
4. Cleanup: Rename `CalendarPreviewLayout`
    - Description: It now lays out the item dialog's timeline, the month colour view (`within:` a window) and the day overview's chart, so "Preview" no longer fits. Something like `DayTimelineLayout`. Touches the item dialog, `MonthCalendarView`, the day overview, the layout's tests and the docs; agree the name with the author first
4. Cleanup: Month view edits skip undo at the store
    - Description: `BlockStore` always records into the global journal, and `RootView` clears it after each month-view edit (`finishEditing`, `toggleTaskDone`). Every new calendar write must remember to clear it. Replace with a store-level way to not record (e.g. `undoable: false`) or a journal scoped to the page. Settle together with the next item, which may replace it
4. Cleanup: Undo only for content blocks, if possible
    - Description: Cmd-Z would cover only content blocks (text, headings, to-dos, notes). Creating, editing, ticking off or deleting an event, task or cloud would no longer be undoable, from the project page included
    - **Remind the author when starting this**, before writing code: check whether it makes the existing undo mechanism simpler or more complex, both contextually (the rules to know and explain) and in the implementation. If it comes out more complex, stop and decide with the author whether it's still worth doing
    - For that check: today the journal never looks at a block's type, and it restores a parent's whole `children` list. A project's `children` holds calendar and content blocks together, so an unrecorded calendar edit between two content edits could leave the list an undo puts back out of date. Look also at content blocks inside an event or cloud, which are deleted with it
5. Feature: Calendar view heatmap
6. Feature: Calendar block priorities
7. Feature: Area page
    - Description: A page for an area: its projects as rows at the top, then its own notes, events, tasks and clouds, with a rail that also shows its projects' calendar blocks. Grouping projects in the sidebar, nesting included, is built. Settle the design with the author first
    - Plan: `plans/AREAS.md`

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