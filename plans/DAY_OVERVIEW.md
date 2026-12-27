# Day overview

Status: design under way. What it shows and how it opens settled 2026-12-25. Nothing built.

## What it is

A popup in the month view that shows one day in full, including what the colour view can only count in its "+N" badge: untimed items, and items wholly outside 08:00–22:00.

## Settled

From the author, 2026-12-25:
- **Shows the whole day**: untimed items in a strip at the top, everything else on a scrolling 24-hour timeline, clouds included. Chosen over showing only the hidden items, which would leave most days without an overview, and over a plain list, where gaps and overlaps don't show.
- **Opens with Cmd-click** on a day. Chosen over clicking the day number or "+N", and over hovering.
- **No item details on hover**: the removed hover card (`CalendarItemHoverCard`) gets no replacement for now.

## Assumed, for the author to confirm

- Cmd-click works anywhere in the day box, over an item too. On a busy day, items can cover the whole box in the colour view.
- It works in both month views, pills and colours.
- The highlight that lights up every piece of a hovered item (`CalendarItemHover`) stays: it shows no details.

## Open questions

- What clicking an item in the overview does: open the edit dialog, or nothing.
- Whether tasks can be ticked off there.
- Whether an item can be created from it.
- Whether it is a popover pointing at the day, like the new-item one, or a centered dialog.
- How it is opened from the keyboard. No day in the month can be highlighted by keyboard today.
- What replaces Cmd-T for switching between pills and colours. In the same TODO item, but separate from the popup.

## When it lands

Update `CURRENT_STATUS.md` and remove the TODO item.
