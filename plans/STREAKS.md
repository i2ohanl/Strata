# ✅ DONE

# Streaks

Status: behaviour settled 2026-12-21. Steps 1 to 3 built the same day: the rule (`Features/Streaks/Rule/`), storage (`Features/Streaks/Store/`) and the card with its popup (`Features/Streaks/Card/`, `Features/Streaks/BadgeCatalog/`). Steps 4 and 5, badges on the calendar and dragging them (`Features/Streaks/Badges/`), built the same day. All five steps are built.

## What it is

A named habit, such as "Gym", with a weekly target. Each day it is done gets a pin on the calendar, like marking a paper one, and the sidebar shows how long the streak has run. Doubles as a habit tracker.

## Settled

From the author, 2026-12-21:
- The user names each streak.
- **The smallest unit is a day**: a day is either marked or not. Doing the habit twice in a day counts once, and a streak has at most one pin per day.
- **Target**: a number of days a week, 1 to 7. Daily is 7.
- **Changing the target** applies from that day on: 7-day stretches that began earlier keep the old target, so past days are never judged by a new one. Each target's start date has to be stored.
- **No skipped days**: they make it too easy to keep a streak that should have broken. Rest is already allowed for by the target.
- **The count** is marked days: each one adds 1, those above the target included. A rest day leaves it unchanged.
- **The rule**: any 7 days in a row must hold at least the target number of marked days, or the streak resets to 0. Chosen over calendar weeks (allows up to 8 rest days in a row at 3 a week) and over only limiting the gap between marked days (one every 5 days would keep a 3-a-week streak alive). Accepted cost: after Monday, Wednesday, Friday, the next marked day is due by Monday, and Tuesday breaks it.
- **Stands alone**: a streak belongs to no area or project. Chosen over putting it in an area, such as Gym under Health.
- **Removable**: streaks are a self-contained feature that could be taken out without the rest of the app feeling different to use. So they add nothing to the New Project or Area dialog (that is for containers only), the "+ New" menu or the item dialogs.
- **No ending or retiring**: a streak no longer needed is deleted. Retiring is designed only if the need comes up.
- **Storage**: tables of their own, outside `blocks`. A deliberate exception to "everything is a block": it keeps the feature removable, and with a row per marked day, marks made on two devices both survive v2 sync. Considered: one block per streak with its marked days as a list in `content`; last-write-wins per row would lose one side's marks unless the lists were merged.
- **Tables** (2026-12-21): `streaks`, a row per streak, and `streak_marks`, a row per marked day with the badge's place. A streak's targets are a JSON list in its row, `[{ "start_date", "days_per_week" }]`, the author's simplification of a third table: they change too rarely for v2 sync to lose one. Icon and colour are stored by name, so a symbol or shade can change without touching saved streaks. The limit of 4 is in code. No `deleted_at`; v2 adds it if sync needs it.
- **Creating**: a "+" on the card opens a popup to define the streak's details. If more than 4 streaks are ever allowed, the same popup is where the ones in focus are chosen.
- **How many**: at most 4 running at a time.
- **Sidebar**: a card in the corner showing every running streak. Replaces the first idea of pinning 2 to 3, so there is no pinning and no separate list of running streaks. The author designs its look later.
- **Icons**: each streak has its own icon, an SF Symbol from a set of 8 the author picked: gym `dumbbell.fill`, run `figure.run`, meditate `figure.mind.and.body`, read `book.fill`, study `graduationcap.fill`, code `chevron.left.forwardslash.chevron.right`, focus `brain.head.profile`, anything `flame.fill`. The card shows it with the count.
- **Badge look**: a solid circle in a more saturated version of the palette's colours, with the icon in white inside. These are new colours, only for badges.
- **Marking a day**: pick up a streak's badge from the card and drop it on a day. It stays where it was dropped, anywhere in the day box. No fixed spots.
- **Marking today quickly**: clicking a streak on the card marks today, without dragging.

### Worked example, 3 a week

| Days | What happens | Count |
|---|---|---|
| 1–4 | Marked each day | 4 |
| 5–8 | Rest | 4 |
| 9 | Marked, or it breaks: days 3–9 would hold only 2 | 5 or 0 |

If day 9 is marked, days 10 and 11 must be too.

### What the rule needs in code

- Only 7-day stretches that begin on or after the streak's first marked day are judged. Otherwise a new streak could not count 1 and 2 on the way to 3.
- An unmarked today never breaks a streak, since the day isn't over.
- A streak breaks as soon as a 7-day stretch can no longer reach the target, not when the stretch ends: at 3 a week, on the 5th rest day in it. Found while building. Otherwise a new daily streak that missed day 2 would keep counting until day 7. Once a first week is complete, both give the same result (tested for every way to mark 12 days).
- Marking again after a break starts a new run at 1.
- A break loses the whole streak, recent marks included. So filling in a day 3 or more days back can lower the count, when the longer run it starts has since broken; 1 or 2 days back never does (checked for every way to mark 12 days). Kept by the author 2026-12-28, over restarting from the earliest mark whose run is still unbroken: a miss should mean starting from scratch, and days are only ever filled in a day or two late.

## Settled details

Proposed by the agent, agreed by the author 2026-12-21.

- **Keeping a badge's place**: store x and y from 0 to 1 with each marked day, where 0 and 1 put the badge right against an edge. Nothing is stored in points, so a badge keeps its relative place when the window is resized or the month has 4, 5 or 6 rows, and is never cut off. The same place is used in the pill and colour views.
- Badges are drawn over events and move only when dragged, even if they cover something. Badges in one day may overlap.
- Dragging a badge within its day moves it; onto another day moves the mark there. Dropped on a day that already has that streak, the existing badge moves to the drop point. A drop on a future day, or off the days, is refused without a message, and the badge stays where it was.
- Right-clicking a badge offers Remove.
- A click on the card places today's badge at random in the top-left corner of the box, from 0.1 to 0.4 each way (a little more than its 3×3 grid's corner), about 12 pt off the walls, apart from the day's other badges. Changed by the author 2026-12-21, from the bottom edge, then the top-left quarter: marking is an end-of-day habit, and badges should look pinned by hand. Clicking again removes it. The same action is the way to mark today from the keyboard.
- Badge colours: 8, not 14, because neighbours such as salmon, rose and coral look the same once saturated. Each has at least 3.5:1 contrast with white.

| Badge colour | Hex | From |
|---|---|---|
| Red | `#e5354b` | coral |
| Orange | `#e0620d` | tangerine |
| Gold | `#b27c00` | lemon |
| Green | `#45992b` | celery |
| Teal | `#0c9282` | mint |
| Blue | `#2272e8` | sky |
| Purple | `#8a4be8` | lavender |
| Pink | `#d83aa6` | orchid |

- The popup's fields: icon, colour, name, days a week; its look is under Popup design. The "+" is greyed out while 4 are running. With no streaks the card shows only its title and the "+".
- Editing: right-click a streak on the card for Edit, which opens the same popup.
- Delete: right-click a streak on the card, behind a confirmation that says its badges go too.
- In Project mode the card stays, and clicking still marks today. Dragging does nothing, as there is no calendar to drop on.
- Code: everything in `Features/Streaks/` (`Rule/`, `Store/`, `BadgeCatalog/`, `Card/`, `Form/`, `Badges/`), tests in `StrataTests/Features/Streaks/`. Outside it, only one small hook each in the sidebar (the card), the day box (a layer of badges over it, and where it is for a drop) and `RootView` (the layer a carried badge is drawn in, over the whole window), and the migration, which has to sit in the app's one ordered list.
- Store only the habit and its marked days; work out the count from those.
- Any past day can be marked, future days can't. Marking a forgotten day can repair a broken streak.
- No longest streak: the author doesn't need it, so it is neither calculated nor shown.
- The card shows the deadline, such as "next by Monday".
- Done or not done only, no amounts.
- "Crossing off days" (TODO) stays a separate feature, but the two looks are designed together.

## Card design

From the author, 2026-12-21, starting from their Figma design:
- **Three sizes**: collapsed, a row like a collapsed area's reading "Streaks"; a 2×2 grid, opened by clicking that row; and a list, reached by expanding the grid.
- **Badges are always solid**, with a white icon.
- **A checkbox** shows or hides all streak badges on the calendar, in both views, like the sidebar's area and project checkboxes.
- **Marks on a badge's corner**, on the card only: a small white tick once today is marked, an orange dot when today is the last day to mark it before the streak breaks.

Drawn by the agent on top of that, agreed by the author 2026-12-21:
- The header holds, from the left: chevron, "Streaks", a button switching between grid and list, "+", checkbox. The last one lines up with the other checkboxes. Collapsed, only the chevron, name and checkbox show.
- Clicking the header collapses the card from either size. It always reopens as the grid. The size is remembered across launches.
- A dark panel instead of cream. Counts use the pale palette colour each badge colour comes from.
- Grid: count above the name; deadline on hover. List: "By Thu", "Due today", or "Start today" with nothing running, under the name.
- The checkbox shows in Calendar mode only and is remembered across launches. Hiding badges never changes a streak, and clicking a streak still marks today. Dropping a badge while they are hidden shows them again.

## Badges on the calendar

From the author, 2026-12-21:
- 22 pt, anywhere in the day box, the day number included.
- A plain click does nothing, and a double-click on a badge doesn't open the new-item popup. Hovering shows the streak's name.
- Remove, from the right-click menu, doesn't ask first.
- Each badge leans up to 30° either way, like a pin. The angle comes from the streak and the day, so it never changes and isn't stored.

## Popup design

Redesigned by the author 2026-12-21; the first version, rows of icon and colour circles, was rejected.
- **Two reels**, like a slot machine's: icons on the left, colours on the right, with a large badge between them combining the two. Each is a dark track of large circles that loops round. A white ring marks the selected one; the circles above and below fade and are cut off by the track's edge, so it doesn't look as if there are only three. Scroll, drag, click a neighbour, or use the up and down arrows.
- **Name** under the reels.
- **Days a week** is a slider with seven stops, in the badge's colour, under the words "3 days a week". No line about rest days.
- **A round "?"** at the bottom left, level with Cancel and Save, only brightens on hover. What it explains is still to be decided.

## Build order

Each step is checked by the author before the next.

1. **The rule** (done 2026-12-21): pure logic, with tests. From marked days and targets it works out the current count and the day the next mark is due.
2. **Storage** (done 2026-12-21): the migration and a streak store (create, edit, delete, mark, move and remove a badge), with tests.
3. **The card and its popup** (done 2026-12-21): create, edit, delete, and click to mark today. Follows Card design above.
4. **Badges on the calendar** (done 2026-12-21): drawn in both views at their saved place, right-click to remove, and the card's checkbox to hide them all.
5. **Dragging** (done 2026-12-21): from the card onto a day, then moving badges within and between days. Try the clash with `newItemDrag` first.

## Rules to update when built (each needs the author's OK)

- Done: `CLAUDE.md` and `agentDocs/DATABASE_DESIGN.md`: streaks have their own tables, and why. v2 sync has to cover them.
- `agentDocs/TODO.md`: an item pointing here, from now until it is built.

## Notes for building

From reading the month view on 2026-12-21, nothing tried yet:
- Tried system drag and drop (`draggable` and `dropDestination`) first; the author found it clunky: a copy is picked up while the original stays, and it lands off from where it was let go. Replaced with a plain drag gesture (`StreakBadgeDragging`): the badge itself is lifted, follows the pointer from the point it was grabbed, and lands exactly where it is let go. It is drawn in a layer over the whole window, so it can cross from the card to the calendar; each day box reports where it is on screen.
- `MonthCalendarView.newItemDrag` turns a drag between days into a new multi-day item. A drag that starts on a badge takes priority over it (checked in the app 2026-12-21).
- `brain.head.profile` is hard to make out at 20 pt. Check it at the real badge size; `brain.fill` is a possible swap, if the author agrees.
- Every icon and colour is one line in `StreakCatalog` (`Features/Streaks/BadgeCatalog/`); add a line to add one.
- The keyboard treats the card as the sidebar's last rows: the list's Tab goes on into it (`ProjectSidebar+Keyboard`). To check Tab past its ends, Strata has to be the active app: in the background it has no key window, and leaving the card falls back to going round.
