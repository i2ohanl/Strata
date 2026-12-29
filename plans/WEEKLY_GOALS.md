# Weekly goals

Status: first draft with mockups, 2026-12-30. Nothing is built. Only the points under "From the author" are settled; everything else is proposed by the agent and waits for the author.

## What it is

One goal for the week, such as "Finish a full draft of the literature review", always in view on a card in the sidebar. The card opens into a page when the goal needs more room. Older goals can be browsed, and goals set for this week or a later one.

Mockups: [Strata weekly goals](https://claude.ai/artifact/Y6teoQV8p1fVvE4WYZBZeX), private to the author. Three pages: Card, New goal and Page. In "Card A: band (try it)" the arrows, the done circle and the steps button work. All the goals in it are made up.

## From the author

2026-12-30:
- Similar to streaks: a card in the sidebar, which can open into a page if it needs more space.
- The card shows the current week's goal.
- Old goals can be browsed, and goals created for the current or a future week, with some descriptors.
- Goals can be blocks, so that they can hold notes and the like.
- The look comes from the streak card and the new creation popups.
- Features like this and streaks should one day be plug and play. How is undecided.

## Proposed: how it behaves

- **One goal a week.** It is a focus, not a list; smaller parts are steps inside it. A week can also have none.
- **Weeks run Sunday to Saturday**, like the month grid.
- **What a goal has**: a title, its week, a colour, an optional "Why it matters", and a done state. Inside it, any content blocks.
- **Steps are the to-dos directly on the goal's page**, not a new thing. The card counts them ("2 of 4 steps"). With none, it shows no count.
- **Done is set by hand.** Ticking every step doesn't finish the goal, and finishing the goal doesn't tick the steps.
- **A week that ends without it done** says "Not finished", in grey. No red and no count of misses: streaks already do that job. It can still be marked done later.
- **Carry over**: on an unfinished past goal, a button makes a new goal in the next free week, with the same title, colour and reason and the steps left over. The old goal stays as it was, so the history is true. Nothing carries over by itself.
- **No reminders**, and nothing on the calendar, in the first version.

## Proposed: the card

Above the streak card, with the same panel, header and controls, in both modes.

- **Card A, the band** (recommended): the goal is a solid band in its colour, as in the creation popups, with its done circle. Under it, seven marks for the days of the week with today lit, then the steps and the days left.
- **Card B, the ring**: the goal beside a ring of its steps, closer to a streak's list row. Shorter, but quieter, and the ring is empty for a goal with no steps.

For card A:
- **Three sizes**, as on the streak card: collapsed to one row with the goal's name, open, and open with its steps, which can be ticked there. The size is remembered.
- **The arrows** in the header move a week at a time. Moving away replaces "This week" with the dates; clicking the dates goes back to this week. The card starts on this week at each launch and when a new week begins.
- **Clicking the band** opens the page. Clicking its circle marks it done.
- **A week with no goal** shows a dashed band, "Set a goal for this week", which opens the popup on that week. A past week with none says "No goal" and can't be clicked.
- **"+"** opens the popup on the first week from now without a goal.
- **Keyboard**: Tab goes from the sidebar's rows to this card, then to the streak card. Left and Right change the week while the header has focus.

## Proposed: the popup

The project dialog's layout and pieces, following `DIALOG_REDESIGN.md`.

- **The left column lists the weeks**, with their goals, and the band sits at its own week. Changing the week moves the list behind the band, which stays put, as the item dialog does with hours.
- **Fields**: Week, Colour, Why it matters, First steps. Only the title is needed.
- **Week** opens a menu, and Up and Down move it by a week. Weeks that already have a goal are skipped, and past weeks aren't offered.
- **First steps** become to-dos on the page. Return adds another line and Cmd-Return creates, as in Notes.
- No tabs, as there is only one kind of thing to make.
- Only for creating. A goal is edited in place on its page, like a project.

## Proposed: the page

Laid out like the project page.

- **Header**: the week and days left where a project shows its area, then the colour bar, title and reason, all edited in place. On the right, Mark done (or Carry over… for an unfinished past goal) and delete, which asks first.
- **Left**: the block editor: to-dos, text and headings, and notes once they have a page.
- **Right**, where a project has its rail: every week with a goal, grouped as Coming up, This week, then by month. This is where older goals are browsed.
- **Calendar | Project** stays in the toolbar with neither side selected; clicking one leaves the page.

## Proposed: storage

A goal is a new block type, `goal`, a row in `blocks` like the rest. Content blocks can only point at another block as their parent, so a goal in a table of its own, as streaks are, couldn't hold notes.

- **Its parent is `NULL`.** This changes a rule: today only top-level areas have none. The other choices are worse: a goal in a project ties the week to one project, and a goal in an area breaks "an area holds areas and projects" and would show up wherever areas are listed.
- **It needs a fourth group.** It has a week, so it isn't a container; it isn't drawn on the calendar or in a project, so it isn't a calendar block; and it stands alone, so it isn't a content block. It holds content blocks only.
- **`time`** holds only the week's first day. **`content`** holds the title, colour, reason and done state.
- **No migration.** `type` is free text and both blobs already exist.
- **One goal a week** is checked in code when saving, in the same transaction, as with clouds overlapping.

Read in the code, 2026-12-30, not tried: the sidebar, the calendar and reminders all fetch rows by type, so a goal wouldn't appear in any of them by accident.

## Plug and play

**Recommended: don't design it yet.** Build this as the second feature, in `Features/WeeklyGoals/`, and share only what both turn out to need. Two real features will show what a general way in has to cover; a guess now would be shaped by streaks alone.

What the two have in common, and so the likely shape of it later:

| | Streaks | Weekly goals |
|---|---|---|
| Card in the sidebar | yes | yes |
| Card's stops for Tab | yes | yes |
| Popup to create | popover | dialog |
| Page | no | yes |
| Drawn on the calendar | badges | no |
| Storage | own tables | a block type |

- **Share now**: the card's panel and collapsing header, which move from `Features/Streaks/Card/` to `Core/Sidebar/`, and the order Tab visits the cards. The sidebar names the streak card directly today, and a second card would mean writing that twice.
- **The cost of goals being blocks**: they can't be removed as cleanly as streaks. The type has to be in `BlockType`, `BlockPayload` and `BlockRecord` in `Core/`, and taking the feature out means deleting its rows as well. How a feature can add its own block type is the hardest part of plug and play, and this feature is a real case to settle it with.

## What the code needs

- **The page depends on the shared page model.** `ProjectPage` owns all the block editing and undo. `agentDocs/TODO.md` ("Notes page for note block") already says to extract these into one model before a second page uses them, and that the project page is to be rethought first. The goal page would be that second page. The card and popup don't depend on it.
- **Undo**: steps ticked on the card go through `BlockStore`, so they would land in the open project page's history. Month view edits clear the journal for this reason; the "Month view edits skip undo at the store" cleanup in TODO would solve both.
- **Creating and deleting a goal** can't use `BlockStore.insertChild` or `deleteChild`, which need a parent. The feature's own store does both, as `ProjectStore` does for projects.
- **The card and the page show the same goal**, so ticking on one has to update the other. One store should hold it.
- **`MainMode`** has only calendar and project; the page is a third place to be.
- **The new week**: the card has to notice Sunday arriving while the app is open. The streak card already redraws every minute.
- **v2 sync**: two devices could each make a goal for the same week. Settle with sync.

## Questions for the author

In the order they affect the design:

1. **One goal a week, or several?** Recommended: one, with steps inside it. Several would make the card a list and change the popup.
2. **Card A or card B?** Recommended: A.
3. **Is a goal without a parent, in a fourth group, acceptable?** It changes the block model in `CLAUDE.md`.
4. **Do weeks start on Sunday**, like the month grid, or on Monday? With Sunday, a weekend is split between two goals.
5. **Should a goal be able to point at a project or area?** Recommended: not at first. Its colour can match one by hand.
6. **Is Carry over wanted**, and is "Not finished" the right word?
7. **Should the week's row in the month view show the goal?** Left out here, but it is the natural next place for it.

## Build order

Suggested. Each step leaves the app working and is checked by the author before the next. It starts once the questions above are answered, and after the dialog redesign is finished, as both touch the same shared pieces.

1. **The rule**: weeks, days left, the next free week, steps counted; pure logic, with tests.
2. **Storage**: the `goal` type and the feature's store (create, edit, mark done, delete), with tests.
3. **The shared card shell**: moved out of streaks, with no change to how the streak card looks or behaves.
4. **The card**: this week, browsing, done, sizes and keyboard. Until step 5, "+" and the empty band do nothing yet.
5. **The popup.**
6. **The shared page model**, taken out of `ProjectPage` with no change in behaviour. This is TODO's own first step for the notes page.
7. **The page**, with its list of weeks, and Carry over.

Steps 1 to 5 are useful without the page: a goal can be set, seen, browsed and finished from the card. Until step 7, clicking the band has nowhere to go, so a goal's title and reason can't be changed; if that gap would last, the popup needs an edit mode.

## Not in this plan

- Monthly or yearly goals, scores, charts and statistics.
- Goals on the calendar, and reminders.
- A plugin system.

## Rules to update when built (each needs the author's OK)

- `CLAUDE.md`: the fourth group, and which blocks can have a `NULL` parent.
- `agentDocs/BLOCK_SPECIFICS.md`: the `goal` type and its parenting rule.
- `agentDocs/DATABASE_DESIGN.md`: a goal's `time`, and any new settings keys.
- `agentDocs/CODING_STANDARDS.md`: `Features/WeeklyGoals/` and the shared card shell.
- `README.md`: goals among the types of block.
- `agentDocs/CURRENT_STATUS.md`: what is built.
- `agentDocs/TODO.md`: an item pointing here, from now until it is built.
