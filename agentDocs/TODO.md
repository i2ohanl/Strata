# TODO Items

This file contains all features and items that are yet to be developed. All todo items may not make it into the build, all items may not be worded in the most descriptive way.

Each item is two things:
- Feature: One liner on what it is
- Description: (optional) details on the feature

Items are sorted in phase order. Within phases, items are maintained in priority order. Order to be decided and maintained by agent if not explicitly provided

## Phase v0
1. Feature: Clean code
    - Description: Clean up code up to coding standards-
2. Feature: Calendar view
    - Description: Month view is built (read-only, all projects). Remaining: project filter, click a pill to edit, clouds, a title that carries across a bar's days

## Phase v1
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
4. Bug Fix: Crowded Calendar preview
    - Description: Side-by-side blocks compress text to "..."
5. Feature: Calendar view heatmap
6. Feature: Calendar block priorities

## Phase v2
1. Feature: Sketching
    - Description: a toggle for roughing out a day (pencil → marker). Purely temporary. Sketches are discarded or committed within a single sketch-mode session — there is no revisiting a sketch on a later day. Leaving sketch mode with uncommitted sketches requires a confirm; a refresh wipes them.
2. Feature: External calendar import/export
3. Feature: User defined tags

## Phase v3