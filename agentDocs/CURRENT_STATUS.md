# Current status

What is built and working on `main`, by feature.

## Foundation
- Skeleton and GRDB
- Debug builds are a separate app, Strata Dev: own bundle id (`com.rohan.Strata.dev`), database, name and icon (`AppIconDev`)
- v1 migration (`blocks` and `settings`)
- `BlockStore` for operations every block shares
- `ProjectStore` for projects
- `area` block type (Container group, `title` only) and the `areas` migration: one constant "Other projects" area holds every project, its id in `settings.default_area`; a new project goes into it unless another area is chosen, and a deleted one leaves its `children`

## Areas (the area page is still to come, plan in `plans/AREAS.md`)
- Sidebar groups projects by area. An area is a row like a project row (`AreaRow`), with a chevron in place of the colour bar; clicking the row collapses or opens it; projects are indented under it. Area rows are never selected. Collapsed state remembered (`settings.sidebar_collapsed_areas`)
- Order: user areas in `settings.sidebar_area_order`, then Other projects, hidden while empty; projects follow their area's `children`
- The sidebar's bottom button is a "+ New" menu: New Project, New Area. Each opens the New Project dialog on its own tab
- New Area Inside and Rename edit the name inline (`AreaNameField`): Return or leaving the field saves, Escape cancels (caught on key press, since Escape otherwise ends editing and saves), a blank name isn't saved
- Right-click a user area for New Area Inside, Rename and Delete…; Delete is greyed out while it holds anything and asks for confirmation; Other projects has no menu
- Drag in the sidebar (`List` `onMove`): a project joins the area whose rows are just above the drop, at that spot; dropped just below a collapsed area it goes last and the area opens. Other projects and the New Area row can't be dragged. Not undoable. Drop logic is pure in `SidebarRows` (`Core/Sidebar/`)
- Area menu in the New Project dialog (its Area field, starting on Other projects) and in the project header, as small grey text above the title; both list every area, Other projects included, then "New area…"
  - "New area…" turns the menu into a name field; Escape brings the menu back
  - Dialog: the new area is saved in the same transaction as the project, so Cancel leaves nothing behind; left unnamed, the area picked before it is used
  - Header: picking an area moves the project to the end of it, and opens it if collapsed; Return or leaving the field creates the named area and moves the project in. Not undoable
- In Calendar mode hovering an area row shows a neutral grey checkbox (`CalendarFilterCheckbox`, shared with project rows) that shows or hides all its projects in the month view; a dash when only some are shown, and clicking that shows them all. At rest it stays visible on a collapsed area that is checked or dashed; an open area's is hidden so it isn't taken for a project's, and so is an unchecked one. Derived from the projects (`CalendarFilterState`), not stored. An empty area has none
- Nested areas: they nest to any depth; a sub-area's `parent_id` is its area, whose `children` lists sub-areas before projects. `createArea(in:)`, `moveArea(into:at:)`; putting something in a collapsed area opens it and the areas around it; Other projects holds no sub-areas
  - Sidebar: each level is indented, sub-areas above their area's projects (`SidebarRows.depths`); collapsing an area hides everything under it
  - Right-click a user area for New Area Inside: opens the area and names the new one in place, after its sub-areas
  - An area's month filter checkbox covers the projects at every depth under it (`projectsInBranch`)
  - An area drags with everything under it: just below an open area's row it goes inside as the first sub-area; below a collapsed area or a project it goes after that area, at its level. Dropped back in place, a row still joins an area ending just above it
  - Both Area menus indent sub-areas under their area (`AreaMenuEntry`); the closed menu shows only the area's own name
- Keyboard in the sidebar (`plans/Sidebar traversal/`): Tab, Shift-Tab and the arrows move a tint-bordered highlight between rows, areas included, without opening anything
  - Tab leaves at either end; in the calendar, where nothing else takes focus, it goes round. The arrows stop at the ends
  - Hidden after a click, but the next key press carries on from the clicked row
  - Enter on the highlighted row: on the project page it opens the project, or opens or closes an area, and the sidebar keeps the keyboard; in the calendar it does what the row's checkbox does. An area's checkbox also shows while its row is highlighted
  - Typing a letter does nothing: the list would otherwise open a project whose name starts with it
  - Cmd + (the "=" key) opens the highlighted area; Cmd - closes it, or the area holding the highlighted project, whose row then takes the highlight. View ▸ Open Area and Close Area, greyed out when there is nothing to do
  - Shift-Cmd + and Shift-Cmd - open and close every area, sub-areas and Other projects included, from anywhere but a dialog. View ▸ Open All Areas and Close All Areas
- Area operations in `ProjectStore+Areas.swift`, moves in `+Moves`, ordering in `+SidebarOrder`, the area a project goes into in `+AreaTarget`; settings reads and writes are on `Database` (`Database+Settings.swift`) so they share a transaction with the blocks

## Streaks (plan in `plans/STREAKS.md`)
- A habit marked by day, with a target of 1 to 7 days a week: any 7 days in a row must hold the target, or the count goes back to 0 (`StreakProgress`)
- Not blocks: own tables (`streaks`, `streak_marks`) and own folder, `Features/Streaks/`
- `StreakCard` at the bottom of the sidebar, in both modes; at most 4 streaks, all shown
  - Three sizes: collapsed, a 2×2 grid and a list. The header collapses or opens it, always as the grid; the size is remembered (`settings.streak_card_size`). With no streaks, only the title and "+"
  - Clicking a streak marks today, clicking again removes it
  - A white tick on the badge means marked today, an orange dot due today; the list also says "By Thu", "Due today" or "Start today"
  - "+" opens `StreakForm` (`Features/Streaks/Form/`) in a popover: looping reels for icon and colour (`StreakReel`) with the badge between them, the name, and a slider for days a week. Its "?" (`HelpMark`) has no text yet. Right-click a streak for Edit and Delete; Delete asks first
  - Calendar mode adds a checkbox for showing badges on the calendar (`settings.streak_badges_hidden`)
- Badges on the calendar (`Features/Streaks/Badges/`): each marked day shows the streak's badge, 22 pt, at its saved place anywhere in the day box, in both month views, over events and the day number (`DayStreakBadges`, the one hook in `MonthDayCell`)
  - Clicking a streak on the card adds or removes today's badge at once, at a random spot in the box's top-left corner (0.1 to 0.4 each way), about 12 pt off its walls, apart from the others (`StreakBadgePlace.scattered`)
  - Each leans up to 30° either way, worked out from the streak and the day, not stored (`StreakBadgeTilt`)
  - Hover shows the streak's name; a click does nothing, and a double-click doesn't open the new-item popover
  - Right-click for Remove, without asking first
- Dragging badges (`StreakBadgeDragging`, a layer over the window from `RootView`): drag a streak from the card onto a day to mark it, or a badge within or between days to move it. The badge itself lifts out, follows the pointer and lands exactly where it's let go, leaning as it will on the day under it. Starting on a badge never starts the new-item drag. A future day, or anywhere off the days, doesn't take it. Dropping turns hidden badges back on. In Project mode nothing is picked up
  - Keyboard: Tab and the arrows go on from the sidebar's last row through the card; Space or Return does what a click does
- The 8 icons and 8 colours are listed in `StreakCatalog`
- Not undoable

## Projects
- Sidebar list, grouped by area
- Sidebar marks each project with a thin colour bar, like the header's
- New Project dialog (`ProjectDialog`): a Project tab with name, area, description and colour from a fixed palette, and an Area tab with name and an "Inside" menu (None is the top level; Other projects isn't listed)
  - Opens from "+ New" ▸ New Project or New Area, or Shift-Cmd-N (File ▸ New Project or Area…) from anywhere, with no projects too; off while a dialog is open
  - Starts on Project, or on Area from New Area, always with the name focused; Cmd-1 and Cmd-2 switch tabs, keeping the name
  - Creating a project opens its page; creating an area stays where you were
  - Look (`plans/DIALOG_REDESIGN.md`): the new project or area is a full-colour band, dashed until it has a name, with the title typed on it. The left column shows the sidebar's areas and projects, all open, with the band where the new one will land (`NewBlockPlacement`). An area's band is grey
  - Fields are plain text under a small label, with a blue box on the focused one. Colour shows its name and opens `PalettePicker`; the description's count shows from 150 of 200; a failed save shows its message under the band
  - Keyboard (`ProjectDialogFocus`): Tab and Shift-Tab go round name, Area, Colour, Description, Cancel, Create and the tabs, and never leave the dialog. Space or an arrow opens Area, Inside and Colour; the arrows move, Return picks, Escape closes only the menu. Left and Right switch the tabs. Return creates from any field, or goes to the name when it's blank; on Cancel it cancels. The tabs show ⌘1 and ⌘2; no other keys are shown
  - Its shared pieces are in `Core/UICatalog/DialogForm/`, shared with the create-item popup
- Project page header: area, title, description, "Updated" date, delete behind a confirmation
- Header edits in place: title and description save on a typing pause (like content blocks), on Return and when the page is left; a blank title isn't saved and is put back when focus leaves
- Thin colour bar before the title opens the swatch popover
- Fixed palette of 14 colours (`ColorPalette`), picked from two rows of seven (`PalettePicker`); calendar items use the same picker
- Colour stored as a lowercase hex string
- No edit dialog

## Content blocks on the project page
- `text`, `header_2`, `todo` and `note` rows
- Edit in place, saved on a typing pause and when focus leaves
- Return splits or continues
- Backspace at the start merges
- Arrow keys cross blocks
- Drag to reorder
- `/` menu for `text`, `header_2` and `todo`
- Hard deletes: the block and everything inside it are removed for good

## Undo / redo
- Edit ▸ Undo and Redo, Cmd-Z and Shift-Cmd-Z
- Covers every edit to blocks on the project page, typing included
- One global in-memory stack, 100 entries at most
- Cleared when the app quits, when the project page is left, and when a project is deleted
- A burst of typing is one undo step
- Project-level changes (rename, recolour, delete) are not undoable

## Upcoming rail
- Right side of the project page
- Groups the project's events, tasks and clouds as Today, Tomorrow, This week and an expandable Later
- Today and Tomorrow use a shared linear clock (30 min = one task row)
- Overlapping blocks sit side by side
- "Now" line and hatching over elapsed time
- Tasks can be ticked off
- Clicking a row opens it to edit

## Create-item popup (`plans/DIALOG_REDESIGN.md`)
- `TimelineItemDialog`, opened from the rail's "+" or Cmd-N, and for editing (below). The month view's popover (`NewItemPopover`, under Calendar month view) is the same form without the timeline; what they share is at the top of `ItemDialog/` (`ItemForm`, `ItemDialogTopRow`, `ItemDialogFooter`, `ItemDialogSave`)
- The new item is a full-colour band across the dialog, with the title typed on it. Its left end sits at its time on a timeline of every project's items, each in its own colour
  - The band stays put and the hours move behind it: about an hour before the start and five after, past midnight too. A longer item runs down the timeline and off the bottom
  - An event is solid, a cloud the same shape but muted, a task a line with its circle; with no time, a dashed band (a dashed line for a task) above the morning, and the day's other untimed items above that
  - What it overlaps goes in columns beside it, tasks included; when several share that space, a line under the band names them
  - Under an hour, its timeline end is as short as it lasts, half an hour at least. Past midnight the next day's name marks the line; from 24 hours on, the timeline shows a row per day
- Cmd-N (File ▸ New Item…) works from anywhere and opens it as "+" does: on the Task tab, due today, with an event or cloud starting at the next half hour
  - On a project page it starts in that project; on the calendar, in the project an item was last created in (`ProjectStore.newItemProject`). Either way the page behind stays where it was
  - Created from the calendar, an item can't be undone, like the month view's other edits
  - Off while a dialog is open or with no projects. Replaces the system's New Window
- A tab each for task, event and cloud (Cmd-1, Cmd-2, Cmd-3)
- Task: due date and optional time. Event: Timed switch, with start and end, or a day and a length (30 min when left blank). Cloud: start and end
- Project, Colour ("Same as <project>" until one is picked), Location (not for tasks) and Notes
- No item stores a colour unless one was picked for it, clouds included
- Keyboard (`ItemDialogFocus`): Tab goes round every field and never leaves the dialog; Up and Down move a time by 15 minutes and a date by a day, the start carrying the end along; Space flips Timed and opens dates, Project and Colour; Return creates, or goes to the field to fix; in Notes it adds a line and Cmd-Return creates
  - In a date's calendar the arrows move by a day or a week, Return or Space picks and Escape closes only the calendar
- Creation goes through `BlockStore.insertChild`
- Errors show under their field, and Create is dimmed: an end before the start (only the start is marked on the timeline), a missing time (the band fades out)
- A cloud that overlaps any other cloud, in any project, can't be created: as soon as the times overlap, a message names the one it hits, which is outlined on the timeline (`CalendarItemDraft.clashingCloud`)

## Edit and delete popup (`plans/DIALOG_REDESIGN.md`)
- Clicking a rail row (anywhere but a task's box), or a pill or bar in the month view, opens `TimelineItemDialog` in edit mode, filled in by `CalendarItemDraft(editing:)`
- The type is plain text in place of the tabs, and the project is fixed. The Timed switch stays for events: an untimed one switched on starts at 08:00 on its day (the next half hour if that's today) and keeps its length
- A finished task's circle is filled with a tick and its title is grey; saving keeps its done state
- A colour no longer in the palette is kept and shows as "Custom" with a dot in its real colour, until another is picked (`CalendarItemDraft.colorHex`)
- The edited item is left out of the timeline and of the live cloud overlap check
- Save goes through `BlockStore.updateCalendarItem`, which keeps the block's id, place and a task's done state, and checks cloud overlap again, ignoring the cloud itself
- Delete, bottom left, asks "Delete this event for good?" along the bottom of the dialog (`DeleteQuestion`); nothing else in the dialog can be used until it is answered
- Keyboard: Tab leaves out the tabs and the project, and ends on Delete, after Save. The question opens on "Delete event", so Return deletes; Tab moves only between its two buttons; Escape keeps the item and goes back to Delete. Holding Return down doesn't answer it
- Save and delete are both undoable from the project page
- The rail reloads through `itemsRevision`

## Calendar month view
- The app opens in Calendar mode
- "Calendar | Project" toggle in the window toolbar; picking a sidebar project switches back to the project page
- The toggle is disabled and dimmed while any dialog is open
- Month grid, Sunday first, only the weeks that hold a day of the month (4 to 6), with the month and year, previous and next buttons and Today
- Shows events and tasks from every project, in the block's own colour or else its project's
- Event is a tinted pill, task a pill with a done circle; clouds are left out
- Clicking a task's circle ticks it off: project-colour fill with a dark tick, like the sidebar filter's checkbox
- A tick that fails to save, or a month that fails to load, shows an error alert (shared `errorAlert`, also used by the project page); a failed tick reloads the month
- A multi-day event is one bar across the week, on the same row each day
- "+N more" when a day has more than fit
- No hover card on pills (removed 2026-11-23)
- Hovering an item highlights every piece of it at once, so a multi-day event lights up on all its days and weeks, in both pills and colour view (shared `CalendarItemHover`)
- Clicking a pill opens `TimelineItemDialog` in edit mode, the same as a rail row: read, edit, delete
- Edits made here are not undoable; the journal is cleared after each, so they can't be undone later from a project page
- Pure logic in `MonthGrid`, `MonthDayEntries` and `MonthWeekLayout`; loaded through `ProjectStore.calendarBlocksAcrossProjects`
- Both modes share one sidebar row (`ProjectRow`): clicking it opens the project, it shows the pointing-hand cursor and a very faint rounded highlight on hover (`.rowHoverHighlight`). The only difference: in Calendar mode it adds a checkbox in the project's colour (dark tick when on) that filters the month view without navigating, and no row stays selected
- Cmd-T (View ▸ Show Colours / Show Pills) switches the month view to a colour view and back; not remembered across launches, and off while a dialog is open
- Colour view: time runs left to right in each day box, 08:00 to 22:00 (`MonthDayWindow.minutes`); placed events are full-height bars at their own time, overlapping ones stacked as rows; each bar is filled with its colour at `.soft`, like a pill, with a 1pt edge in the full colour; a bar running past either edge (a day carried over included) is cut square, left open on that side and hatched (`Hatching`, shared with the rail); tasks are a solid fill of their colour, 30 minutes wide, drawn over events; a grey "+N" badge left of the day number counts what isn't drawn (untimed items and items wholly outside the window); clouds are left out; click-to-edit as for pills, no done toggle, no hover card. Day layout reuses `CalendarPreviewLayout(within:)`
- Every day's number sits the same distance from the top and right of its box. Today's is dark (`.onLightFill`) on a light grey rounded square centred on the number (`.todayChip`), the same in both views; no other day has one
- In colour view the bars fill the whole day box and the day number sits over them (`MonthDayCell.labelFloatsOverItems`). Pill view keeps its own number row
- Day overview (`MonthView/DayOverview/`, plan in `plans/DAY_OVERVIEW.md`): holding Option with the pointer resting on a day for 0.4 s opens a read-only popover beside it, in both views
  - Left, the day's items with titles in their colour: untimed ones first, then the rest in time order. Right, a chart of all 24 hours; clouds are bands behind events, tasks are lines
  - A day with nothing on it gets a small popover: the date and "Nothing planned", no chart
  - Shows what the views leave out: clouds, untimed items and anything outside 08:00–22:00. Projects unticked in the sidebar stay out
  - Opens and closes with the standard macOS animation; moving to another day switches at once, without one; over the popover it stays. Letting go of Option closes it, as do another key, leaving the app or a dialog opening
- Elapsed time is hatched in each day box's background, in both views: past days fully, today left to right across 08:00–22:00 (`MonthDayWindow.minutes`), neutral grey (`.elapsedHatch`), no line at the edge. Pills sit on a solid `.windowSurface` base under their tint, so they cover it. The amount comes from `DayPassage` (`Core/Foundation/Time/`), which the rail's block hatching uses too
- The filter is remembered across launches: hidden project ids in `settings.calendar_hidden_projects`; new projects start shown
- Double-clicking an empty part of a day box, in either view, opens a popover pointing at that day (`NewItemPopover`) to create an event, task or cloud
  - Opens on the Event tab; today starts at the next half hour, any other day (past included) at 08:00; events and clouds run 1 hour (`CalendarItemDraft(on:)`)
  - The item dialog's look and form (`plans/DIALOG_REDESIGN.md`): the title on a full-colour band from edge to edge, muted for a cloud, a line for a task, dashed with no time. An item of a day or more shows its days and length in the band. 404 wide, so the tabs' ⌘ keys fit beside the Timed switch
  - An error makes it taller. A cloud that overlaps another, in a hidden project too, says so as soon as the times overlap
  - Keyboard as in the item dialog: Tab goes round and never leaves it, Return creates or goes to the field to fix, Escape closes an open menu or pop-out first
  - Starts in the project an item was last created in, anywhere in the app (`settings.last_used_project`, `ProjectStore.newItemProject`), even if unticked; with none, or once it is deleted, the first ticked project
  - While open, a placeholder of the new item ("New event" until titled) is drawn in the month with the real pill / colour-view layout; clicking it does nothing
  - Create goes through `BlockStore.insertChild`, clears the undo journal and reloads the month; Escape, Cancel or clicking outside closes it unsaved
  - Not opened with no projects, or while the edit dialog is open
- Dragging from one day box to another, in either view and in either direction, opens the same popover for a multi-day item (`NewItemDays`)
  - While dragging, a "New event" placeholder is drawn across the days; a drag that stays on one day does nothing
  - The popover points at the day the drag was let go on
  - Starts like a double-click on the first day (next half hour today, else 08:00) and ends at the same time on the last day (`CalendarItemDraft(on:through:)`)
  - Cloud keeps the range; Task, or an event made untimed, sits on the first day (untimed with the 30 min default)
- Time fields are read as they are typed, in every item dialog, so a time still being edited counts when Create is clicked (`ItemForm`)
  - Only 24-hour `hh:mm` or `hhmm` counts (`09:30`, `0930`); anything else is ignored and the last valid time comes back on leaving the field

## Notifications (`Features/Reminders/`)
- Events and tasks raise a system notification
- 30 minutes before a placed one starts, or at 08:00 on its day when it has no time
- Clouds and content blocks never notify
- Past reminders are skipped, not fired late
- Policy is hardcoded in `BuiltInReminderPolicy` behind `ReminderPolicy`
- `ReminderPlanner` (pure) plans the nearest 60 reminders
- `NotificationScheduler` replaces what is pending with the plan
- `NotificationSync` watches the `blocks` table and replans on a real change and whenever the app comes to the front
- Skipped in test runs

## Tests
- Models
- Stores, including editing calendar items
- Undo journal
- Slash commands
- Upcoming grouping
- Create-item draft
- Day layout (`CalendarPreviewLayout`)
- The item dialog's timeline, Tab stops and field to fix
- Month grid, day entries, week layout and where each day sits
- Day overview: its list and chart, time labels, and when it opens, switches and closes
- Notifications
- Streaks: the rule, storage, the card's texts and keyboard order, the catalogue, badges' places, scattering and tilt, and each day's badges
