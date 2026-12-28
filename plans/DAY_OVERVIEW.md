# Day overview

Status: the popover is built and tried by the author, 2026-12-28. Opening it from the keyboard and replacing Cmd-T are still open.

## What it is

A popup in the month view that shows one day in full, including what the colour view can only count in its "+N" badge: untimed items, and items wholly outside 08:00–22:00.

## Settled

From the author, 2026-12-25:
- **Shows the whole day**: untimed items, and everything else on 24 hours, clouds included. (First settled as a strip above a scrolling timeline; the two columns below replaced that.) Chosen over showing only the hidden items, which would leave most days without an overview, and over a plain list, where gaps and overlaps don't show.
- **No item details on hover**: the removed hover card (`CalendarItemHoverCard`) gets no replacement for now.

From the author, 2026-12-28:
- **A popover pointing at the day**, like the new-item one. Chosen over a centered dialog: the month stays visible around it, and a day's timeline is tall and narrow. It has to be wider than the create dialog's preview strip, where side-by-side titles shrink to "...".
- **Opens by holding Option and hovering over a day, after a short delay.** It was Cmd until 2026-12-29: nearly every shortcut starts with Cmd, so pausing on one opened the overview by accident. Hovering replaces Cmd-click (settled 2026-12-25), which didn't suit what the overview is for once the author had been using the app.
- **A quick peek: letting go of Option closes it.** Chosen over staying open until a click outside or Escape, and over closing when the pointer leaves.
- **Read-only**, which follows from the peek: no opening items, ticking off tasks or creating items from it. Those stay in the month view.
- **Two columns, nothing scrolls**, from the author's idea and signed off on a mockup. A bit bigger than the new-item popover (340 pt wide; mocked at 460, with the chart 480 tall).
  - Left: a list of the day's items, titles in the item's colour, times under them. Untimed items first, under "Anytime", then the rest in time order. A mark shows the type: bar for an event, circle for a task, soft pill for a cloud.
  - Right: a vertical chart of all 24 hours with a block for each item and no titles. Tasks are thin lines, clouds pale bands behind events, overlapping events side by side. A white "now" line on today.
- **It stays a quick preview.** Items of one project share a colour, so a title is matched to its block by time; that's accepted. A detailed look at a day belongs to the later day view.
- **The list scrolls only if a day has more items than fit** (about 12), which the author expects to be rare.
- **It follows the pointer at once** to another day while Option is held; the delay is only for the first day. While the pointer is over the popover, it stays on its day.

## Assumed

Put to the author 2026-12-28, with no objection:

- Option-hover works anywhere in the day box, over an item too. On a busy day, items can cover the whole box in the colour view.
- It works in both month views, pills and colours.
- The highlight that lights up every piece of a hovered item (`CalendarItemHover`) stays: it shows no details.

## Open questions

- How it is opened from the keyboard. No day in the month can be highlighted by keyboard today.
- Whether streaks can show in it, and in what form. The author wants to explore this; it has its own TODO item.
- What replaces Cmd-T for switching between pills and colours. In the same TODO item, but separate from the popup.

## Build steps

1. Done 2026-12-28: a day's list and chart as pure logic, `DayOverviewLayout` (`Core/CalendarView/MonthView/DayOverview/`), with tests.
2. Done 2026-12-28: the popover's view, `DayOverview`, checked by rendering it with sample items; not reachable in the app yet. A day with nothing on it gets a small popover (220 pt wide) with the date and "Nothing planned", and no chart; the author asked for this after trying it.
3. Done 2026-12-28, with Cmd, changed to Option on 2026-12-29: hover to open (`DayOverview/Peek/`). `DayPeek` holds the rules, with a 0.4 s delay. The author tried it in Strata Dev and it feels right for now.
  - Pressing another key while Option is held ends the peek, so shortcuts don't open it. So does leaving the app, or any dialog opening.
  - `AnchoredPopover` wraps `NSPopover`, because SwiftUI's own popover animates out and in to move. It opens and closes with the standard macOS animation; switching days stays instant, as the author chose.
  - The popover opens sideways, over the next days in that row, so sweeping towards it lands on the popover and stays on the same day.

## When it lands

Update `CURRENT_STATUS.md` and remove the TODO item.
