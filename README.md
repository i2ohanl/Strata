# Strata

## Why it exists

Existing calendars — Google Calendar in particular — have 5 missing features:

- Rigid grouping (one flat list of calendars, no real containment)
- Poor view flexibility (you get what you're given)
- No way to sketch out a day without creating real events
- No priority visibility
- No soft or elastic time blocks — everything is a hard-edged appointment

Strata is a work in progress, and these problems are being actively worked on.

Strata is a calendar shaped around how one person actually plans, rather than a general-purpose product.

## Core concepts

Two ideas are borrowed from Notion:

1. **Everything is a block.** Events, tasks, notes, to-dos, projects and areas are all the same kind of thing, told apart by their type.
2. **Blocks contain other blocks.** An area holds projects, a project holds its events and notes, a note holds its text and to-dos, and so on down.

Streaks are the one exception: see below.

### Types of block

Blocks fall into three groups:

- **Calendar blocks** have a date, and usually a time — events (a span, like a meeting), tasks (a point in time you tick off) and clouds (a block of time set aside for an area of life, like study or self-care, which events can overlap).
- **Content blocks** have no time and live inside another block — notes, to-dos, text and headings.
- **Containers** hold other blocks:
  - **Projects** are bounded, with an end, like a course or a birthday. They hold calendar and content blocks.
  - **Areas** are open-ended parts of life, like university or health. They group projects in the sidebar, and can hold other areas.

### How blocks behave

- **One parent.** Every block sits inside exactly one other block, or at the top level. An event, task or cloud belongs to one project, and a project to one area.
- **Colour follows the project.** A block shows its own colour if it has one, otherwise its project's. Events usually take their project's colour; clouds usually have their own.
- **Deleting is permanent.** Deleting a block removes it and everything inside it. An area can only be deleted once it is empty.
- **Clouds can't overlap.** No two clouds may share any time, in any project. Events, tasks and clouds of different kinds can overlap freely, and are shown side by side.

### Streaks

A streak is a habit marked by day, with a target of 1 to 7 days a week. Any 7 days in a row must hold the target, or the streak starts again from scratch. Each marked day carries the streak's badge on the calendar.

Streaks aren't blocks: a streak holds nothing and belongs to no project, so it has its own tables and can be removed without touching the rest of the app.

## Releases

What each release added, and its known limitations, is in [docs/releaseNotes](docs/releaseNotes/).

## Tech stack

| Layer | Choice |
|---|---|
| UI | Swift and SwiftUI, native macOS |
| Persistence | SQLite through [GRDB](https://github.com/groue/GRDB.swift) |

**Why native.** This is a personal tool on the author's own Apple hardware, so native gives the best macOS experience (system look and feel, correct window and keyboard behaviour). The usual reason to accept cross-platform compromises does not apply.

**Why GRDB rather than SwiftData.** The database schema is designed by hand. SwiftData wants to own the persistence model; GRDB leaves the schema exactly as written.

## Getting started

Requirements: macOS with a recent Xcode. The project targets macOS 26.0.

```bash
open Strata/Strata.xcodeproj
```

Build and run the `Strata` scheme. GRDB is fetched through Swift Package Manager on first build. The app is sandboxed, and its database lives at:

```
~/Library/Containers/com.rohan.Strata/Data/Library/Application Support/Strata/strata.sqlite
```

Debug builds are a separate app, **Strata Dev** (`com.rohan.Strata.dev`, black and white icon), with their own database, settings and notification permission, so both can be open at once. Test runs use this database too:

```
~/Library/Containers/com.rohan.Strata.dev/Data/Library/Application Support/Strata/strata.sqlite
```

To run the unit tests, use Product ▸ Test in Xcode, or:

```bash
xcodebuild test -project Strata/Strata.xcodeproj -scheme Strata -destination 'platform=macOS'
```

## Project layout

```
Strata/Strata/
  App/            Entry point, root view, Undo commands
  Core/           The calendar and organiser itself
    Foundation/   Block types, dates, palette, database, stores, undo
    UICatalog/    Shared colours, styles, swatches
    CalendarView/ Month view, item dialog, shared day layout
    Blocks/       Block editor, project page, areas, upcoming rail
    Sidebar/      Areas and projects list
  Features/       Self-contained features: Reminders, Streaks
Strata/StrataTests/   Unit tests, mirroring the source folders
CLAUDE.md             Context for AI coding agents
```
