# ✅ DONE

# Dialog redesign: "the block is the form"

Status: look signed off on mockups by the author, 2026-12-29. The project and area dialog is built, keyboard included (build order steps 1 and 2, and its part of 7), and approved. The item dialog is built for a new item from the rail's "+" (step 3, 2026-12-30), with its hard cases (step 4). Editing and deleting are built (step 5, 2026-12-30). All of these are approved. So is the month popover (step 6, 2026-12-30). The keyboard path was checked in all three and its gaps fixed (step 7, 2026-12-30), which waits for the author's review. The docs below are updated.

## What it is

A new look for the popups that create things: the calendar item dialog (also used for editing), its compact popover in the month view, and the new project or area dialog. What they create and the tabs stay as they are. What changes is the layout, the styling, and being able to do everything from the keyboard.

The new item is drawn as a full-colour band across the dialog. Its left end is the item in its place on the timeline, or in the sidebar for a project or area. The rest of the band holds the title, and the other fields sit below it.

Mockups: [Strata dialog design languages](https://claude.ai/artifact/HDQpRZCxCstFDTucwu8wQ6), private to the author. Direction B, pages "B: hard cases", "B: keyboard" and "B: project and area". Mockup sizes, in points: item dialog 800 × 500, project dialog 800 × 440, popover 370 × 428 (built 404 wide, see below), left column 264, band 72.

## Settled by the author

- **Direction B**, chosen over a quiet sheet (A) and a form written as a sentence (C).
- **Colour is a labelled field**, not a circle beside the title. The circle looked like a task's done circle.
- **Colours are picked in the app's existing pop-out** (`PalettePicker`), in both dialogs, never in a row of swatches laid out in the form. The palette will keep changing, and that must never mean changing a dialog.
- **The Colour field shows the colour's name.** An item without its own colour says "Same as Thesis", with its project's name.
- **An area's band is grey**, one that isn't in the palette, so it can't be taken for a chosen colour.
- **The project dialog matches the item dialog**, keyboard included.

From the author, 2026-12-29:
- **The timeline shows every project's items**, each in its own colour, so any clash is visible. Today's preview shows only the chosen project's.
- **The timeline doesn't scroll.** The band stays where it is and the hours move behind it when the start changes. It shows about an hour before the start and five after; anything outside that isn't drawn, and a longer item is cut off at the bottom edge.
- **Clouds follow their project's colour**, like events and tasks: only a colour picked for the cloud itself is stored.
- **Events have a Timed switch**, in the dialog and the popover alike. Off, the form asks for Day and Length; on, for Starts and Ends. It replaces three earlier ideas that clashed: a "Remove time" link, treating empty times as untimed, and a length field that appeared by itself.
- **With Timed on, an event needs both times** before it can be created. Untimed always means switching Timed off, in the popover too.

## In the signed-off mockups

### Item dialog

- Tabs top left. For an event, the Timed switch is top right, in the project's colour. Flipping it changes only the Starts and Ends row, so nothing else moves. Tasks have no switch, as their time is optional ("Add time"), and clouds are always timed.
- Below the band, in two columns: Starts and Ends, Project and Colour, then Location and Notes. A field is plain text with a small label above, with no box until it has focus.
- The band shows the times and length on the timeline side. Tasks are a line, with their done circle beside the title. Clouds have a muted fill with light text, and the same corners and text position as events (author, 2026-12-30, unlike the mockups' rounder ends).
- **Overlaps**: the new item takes its own column beside what it overlaps.
- **Lengths**: under half an hour, the timeline end is half the band's height. Past midnight and over several days, it runs down the timeline, which changes to a row per day for several days.
- **No time**: a dashed band at the top of the day. An event with Timed off shows its length (30 min when blank). With Timed on and its times cleared, the band says "Add times". A task is "Due that day", and a cloud needs times before it can be created.
- **Editing**: the type is plain text and the project is fixed, as now. Delete is at the bottom left, and asks "Delete this event for good?" along the bottom of the dialog instead of in an alert.
- **Errors** sit under the field they are about, in today's words. A cloud that hits another outlines that cloud.

### Popover

The same band, fields, buttons and Timed switch, without the timeline. A drag across days puts the dates and length in the band. An error makes the popover taller.

### Project and area dialog

- The left column shows the sidebar's areas and projects, with the new one where it will land: a project last in its area, an area after its parent's sub-areas and before its projects, a top-level area just above Other projects. It moves when another area is picked.
- Project: Area and Colour side by side, then Description. The 200 limit stays, but the count only shows from 150.
- Area: only "Inside".
- "New area…" turns the Area field into a name field, as now, and the area appears on the left as it is typed.
- A failed save shows its message just under the band.

### Keyboard

- Opens on the title. **Tab only moves focus**, in this order:
  - Item: title, Timed, start date, start time, end date, end time (or Day, Length), Project, Colour, Location, Notes, Cancel, Create, tabs
  - Project: name, Area, Colour, Description, Cancel, Create, tabs
- The tabs are one stop; the arrows switch between them. Cmd-1, Cmd-2 and Cmd-3 pick a type from anywhere, as the project dialog does with two.
- Up and Down change a focused time by 15 minutes and a date by a day. Moving the start carries the end along. Typing a time still works.
- Space flips Timed, and opens Project, Area or Colour. The arrows move, Return picks, and Escape closes only the menu or pop-out.
- Return creates from any field, except in Notes, where it adds a line and Cmd-Return creates. In a project's description it creates, since that is a short subtitle.
- Return with a mistake moves focus to the field to fix.
- A focused field has a blue tint and border. The only keys shown are ⌘1, ⌘2 and so on, beside each tab's name: no hints at the bottom and no Return sign on Create (author, 2026-12-29, unlike the mockups).

## Assumed

Put to the author, with no objection:

- An item whose own colour was since removed from the palette shows "Custom" as the name, beside a dot in its real colour.
- Picking the project's own colour makes an item follow the project again, as now. So an item can't be fixed to that colour.
- Flipping Timed off and on again brings the times back.

## What the code needs

- **Colour names** come from `ColorPalette`'s cases, so a new colour brings its own. The pop-out has no arrow-key handling today.
- **A removed colour is lost on editing today.** `CalendarItemDraft(editing:)` drops a stored hex that isn't in the palette, so saving any other change also resets the item to its project's colour. "Custom" needs the draft to keep the hex.
- **Clouds following their project.** `payload(projectColor:)` stores the project's colour in a cloud that has none of its own. It should store nothing, as for events and tasks; drawing already falls back to the project's colour (`displayColor`). `CalendarItemDraftTests` checks the old rule. Clouds saved before this keep their stored colour, since a copied colour can't be told from a picked one.
- **Every project's items.** `CalendarPreview` takes one project's blocks and one project's colour. It needs all of them (`ProjectStore.calendarBlocksAcrossProjects`) and each block's own project colour.
- **Blank times.** Today an event from Cmd-N with both times empty is saved as untimed (`allowsBlankTimes`, `CalendarItemDraft.payload`). That goes, and since 2026-12-30 nothing opens with empty times: Cmd-N opens the item dialog instead.
- **The clashing cloud.** The refusal (`cloudOverlaps`) carries only a title, and comes on saving. Outlining the cloud needs its id, and the cloud can be in another project.
- **Return with a mistake.** Create is disabled while the form isn't valid, so Return does nothing then. It has to reach the form some other way.
- **The area grey** is an interface colour: a new role in `Color+Base.swift`, never in `ColorPalette`. Mocked as `#5c5c61` with light text.
- **`ColorCircleButton`** is only used by these two dialogs and goes away. `PalettePicker` stays, as the project page's colour bar uses it too.
- New views follow the colour tiers, and new boxes use `.standardBox`.

## Check in the real app

- Whether Tab reaches buttons and menus with macOS's Keyboard navigation setting off, and what to do if not. Today it goes round the item form's fields and never reaches Create (reported by the author, 2026-12-28).
- Whether Return creates from each field today. Create is already the default button.
- What Return does today in the multi-line fields (Notes, Description).
- Whether Up and Down can be caught in the date and time fields.
- That Cmd-1 to Cmd-3 work inside the popover.

Found while building the project and area dialog, 2026-12-29:
- Tab skips buttons and menus with the setting off, and with it on it goes on into the window behind. So the dialog moves Tab through its own list of stops (`dialogKeyStop`, `ProjectDialogFocus`).
- Return reaches Create from every field there, the multi-line Description included, as long as Create isn't disabled. It is only dimmed.
- SwiftUI's `Menu` can't be opened by a key, so the fields open a native menu themselves (`PopUpMenu`).
- When a dialog opens, the window can hand the keyboard back to a button behind it, so the dialog asks for it again for a moment (`ProjectDialog.holdFocus`). The item dialog will need the same.
- "+ New" ▸ New Area opens this dialog on its Area tab (author, 2026-12-29). New Area Inside still names the area in the sidebar.
- Still to check: Cmd-1 to Cmd-3 in the popover.

Found while building the item dialog, 2026-12-30:
- Return in Notes adds a line only because the field catches it first; Create moves to Cmd-Return while Notes has focus.
- A field with its own submit action keeps Return from reaching Create, so the time fields have none.
- Keeping focus and moving Tab is now shared by both dialogs (`dialogFocus`, `DialogStop`).

Settled while building the hard cases, 2026-12-30:
- An item of 24 hours or more is drawn against days; anything shorter keeps the hours.
- Tasks inside the new item's time move beside it too, or the band would hide them.
- Where two or more things sit side by side beside the item, they have no room for names, and a line under the band lists what it overlaps (three, then "+N more"). On the days scale there is no such line, as in the mockup.
- A cloud's overlap shows as soon as its times overlap, not on Create (author, 2026-12-30). Return then goes to the start time. Saving still checks too. The popover and editing should do the same.
- Clearing a time field leaves it missing, with the error under it. Typing a new start still carries the end along.
- The bottom right corner of a long item stays sharp, following the author's choice for events and clouds, not the mockups.

Settled while building editing and deleting, 2026-12-30:
- The delete question opens on "Delete event", so Return deletes and Escape keeps the item (author). Tab moves only between its two buttons, and nothing else in the dialog can be used until it is answered.
- Delete comes after Save in the Tab order (author), so Shift-Tab from the title reaches it. The type and the project aren't stops, as they are fixed.
- Holding Return on Delete doesn't answer the question too: only a fresh press does.
- An untimed event switched to Timed starts at 08:00 on its day (the next half hour if that's today) and keeps its length. Before, it could end before it started. Not yet confirmed by the author.
- While a removed colour shows as "Custom", no colour is ringed in the pop-out, and closing it changes nothing.
- The old centred dialog and its calendar preview are gone; `CalendarItemDialog` is only the month popover now.
- The timeline's date sits level with the type tabs, not up by the dialog's top edge as in the mockups (author). The hours start below it, so a little less shows above the band.
- Focus can't go to a button in the same update that adds it, so it moves once the buttons have changed places.

Decided by the author for the popover, 2026-12-30:
- Its tabs show ⌘1, ⌘2 and ⌘3, as in the item dialog. It is 404 wide, not the mockups' 370, so they fit beside the Timed switch.
- **Cmd-N opens the item dialog, the same as the rail's "+"**, with the same defaults: a task, due today, with the next half hour ready for an event or cloud. The popover is only for double-clicking or dragging on the calendar. This replaces the blank Cmd-N popover, so the code for blank times is gone.
- No "now" line on the item dialog's timeline.
- The name of an item just after a several-day event's start can be half hidden behind the band. Left as it is.

Found while building the popover, 2026-12-30:
- Cmd-1 to Cmd-3 work inside it.
- Return in a text field doesn't reach the default button in a popover, though it does in a dialog, so the popover submits from the fields itself.
- Return can run a button's action as it was some updates ago, so saving reads the draft live (`ItemDialogSave`).
- The popover only grows for an error if its content keeps its own height (`fixedSize`).
- A popover can close by itself when it is opened while the app is in the background, as when a tool drives the app. With the app in front it always stayed open, so check it there.
- Cmd-N on the calendar has no open project to start in, so it starts in the one an item was last created in, as the popover does. On a project page it starts in that project and stays on the page, like "+".

Found while checking the keyboard path, 2026-12-30:
- Picking "New area…" by keyboard put the focus on the project's name. A field swapped for another in its place now hands the focus to that one (`DialogStop.returning`).
- In the date pop-out, Return went through to Create instead of picking the day. It now takes its own keys (`DatePopOut`): the arrows move by a day or a week, Return or Space picks, Escape closes.
- After a failed save, Return left the field's text selected, so carrying on typing wiped it. The caret now goes to the end (`DialogCaret`).

## Build order

Suggested. Each step leaves the app working.

1. Shared pieces: the band, the labelled field with its focus look, the Colour field with its pop-out, the tabs and the footer.
2. The project and area dialog, which has no timeline and tries the shared pieces out first.
3. The item dialog for a new item with times, timeline included.
4. Its hard cases: overlaps, short, overnight, several days, no time, and errors.
5. Editing and deleting.
6. The popover.
7. The rest of the keyboard path, in all three.

## Not in this plan

- The project page, the rail, the month view and the streak form.
- Changing the palette itself.

## Rules to update when built

Done 2026-12-30: `CURRENT_STATUS.md`, `BLOCK_SPECIFICS.md`, `README.md`, `CODING_STANDARDS.md`, `TODO.md` and `SAMPLE_DATA.md`.
