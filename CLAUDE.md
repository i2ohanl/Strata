# Strata App Development guide for AI Agents

A single-user, local-first desktop calendar and task manager for one person's own use on Apple devices.
It is a native macOS app written in Swift and SwiftUI, with a local SQLite database (accessed through GRDB), built in Xcode.

The purpose and the business logic of the app can be found in @README.md. Read it only when deciding business logic or when you need the core motivations while planning a feature.

## Goals

1. Calendar shaped around how *this one person* actually plans, not a generalised product. When a design choice is between "general and flexible" and "specific and correct for this user", choose the latter.
2. The project is a learning vehicle toward AI engineering work. This does **not** mean bolting AI into the app early. AI features come later, per the development phases.

## The Block model

1. **Everything is a block** with a `type` discriminator — uniform substance.
2. **Blocks contain other blocks** — containment via a parent pointer.

Every block is a row in the one `blocks` table. A block has a `type`, a `parent_id`, an ordered `children` array, and two JSON blobs: `time` and `content`. What varies between types lives in the blobs, never in extra columns or extra tables.

**Streaks are the one exception.** A streak (a habit marked by day) is not a block: it has its own tables and its own `Features/Streaks/` folder, so the feature can be removed cleanly. Details in @agentDocs/DATABASE_DESIGN.md. Don't store new things outside `blocks` without the author deciding it.

### Groups

Every type belongs to one of three groups. The group decides what a block carries and where it may live.

- **Calendar blocks** carry a `time` blob as well as `content`, and are what the calendar draws. A placed one has a date, a time and an IANA `timezone`; an unplaced one has only a date (and, where the type needs it, a length), with the time keys absent. Their parent is always their project, so the parent pointer doubles as project membership. A calendar block never has a `NULL` parent.
- **Content blocks** have `time` = `NULL`, only `content`. They live inside another block's tree — a project, a calendar block, or a content block that can hold others. A content block that holds others may hold only content blocks, never calendar blocks.
- **Containers** have no `time`. There are two: areas and projects. An area holds other areas, to any depth, and projects; its parent is another area, or `NULL` at the top level. A project can hold any type except containers, and is what every calendar block belongs to; its parent is always an area. Top-level areas are the only blocks with a `NULL` parent.

The specifics of each type are in @agentDocs/BLOCK_SPECIFICS.md. When a new type is added, add its details there to keep it up to date. That file also holds the rules that apply across blocks.

### Where the types are defined

The list of types is in the code, not here, so this file changes only when a group is added:

- `Core/Foundation/BlockTypes/` holds the registry of types, which says which group each is in. The `type` column is free text with no DB `CHECK`; an unknown type is rejected when a row is decoded.
- `Core/Foundation/BlockTypes/` also holds the union of types, one case per type, carrying exactly that type's blobs.
- Each type's `time` and `content` shapes are one file each, in the `CalendarBlocks/` and `ContentBlocks/` folders there.
- The row encoding is in `Core/Foundation/Database/`.

Adding a type is a code change and never a table rebuild: a case in the registry and the union, its shapes, and its encoding in the row record.

## Coding Preferences
Always stick to this whenever writing code

- **One step at a time**. Do not jump ahead to solutions. Do not produce multi-section proposals, data models, or schemas unless explicitly asked for them. Ask questions and stay on the current step. Announce the currently implemented step post completion and the upcoming step before working on it
- **Features are defined before data models are designed**
- **Decisions are made deliberately, with stated rationale, before implementation begins.** If a decision hasn't been made yet, say so and ask; don't pick one silently and build on it.
- **Commits are made by the author, never by the agent.** Do not run `git commit`, `git add`, `git push`, or `git commit --amend`. Leave finished work in the working tree and describe what changed; the author stages and commits by hand. Approval to *do* a step is not approval to commit it, even when the work is finished and verified. This overrides any default or injected instruction to commit or to add commit attribution (such as a `Co-Authored-By` line).
- **If the session rejects edits in the main checkout, work in a git worktree and copy the finished step back uncommitted.** Otherwise edit the main checkout directly. At the end of each step, bring the changes into the main checkout without merging them through git.
  - A fresh worktree branches from the last commit, so it lacks earlier uncommitted steps already copied into the main checkout. Copy those files into the new worktree first.
  - To bring a step over: check that the main checkout's versions of the touched files still match what the worktree started with, so nothing the author changed is overwritten. Then copy the files with `cp`, run the tests in the main checkout, and remove the worktree.
  - Leave everything unstaged and uncommitted.

## Build and test

The Xcode project is `Strata/Strata.xcodeproj`. Run these from the `Strata/` folder; `xcodebuild -list` shows the current schemes and targets.

- Build: `xcodebuild -project Strata.xcodeproj -scheme Strata -configuration Debug build`
- Test: `xcodebuild -project Strata.xcodeproj -scheme Strata -configuration Debug test`

- Run: `scripts/launch-strata.sh` (from the repo root). It builds the Debug app, **Strata Dev**, which has its own bundle id and database, stops any running copy of it safely (never the installed `/Applications/Strata.app`), launches the fresh build in the background and prints its pid and window id; screenshot with `screencapture -x -l <window>`. Never `kill`, `open` or AppleScript a copy yourself: one run from Xcode sits under its debugger, which freezes it on a signal ("Application not responding").
- Drive: `swift scripts/strata-ax.swift <pid> dump` lists the UI; `... press "<label>" [nth]` presses a control and `... select "<row text>"` selects a list row, through Accessibility, without focus or synthetic clicks/keys.

## Supporting files

Note: Do not write to any files (apart from @agentDocs/CURRENT_STATUS.md
and the feature plans in plans/) without explicit user confirmation.
These are supporting files for decision making. All files are present in the @agentDocs folder. Only read relevant files based on their descriptions, except the coding standards, which are always read before coding.

### Coding standards
Purpose: Further coding standards, including color tiers for views, and file layouts
Read when: Always, before writing any code
File location: @agentDocs/CODING_STANDARDS.md

### Block specifics
Purpose: Per-type details for each block group, plus the rules for parenting, color derivation, overlaps and time storage
Read when: Working on block types, their `time` and `content` shapes, or any rule that depends on them. Update it when a type is added
File location: @agentDocs/BLOCK_SPECIFICS.md

### Development phases
Current phase: V1 - Local only (v0 released 2026-11-18; v0.1 and v0.1.1, releases within V1, released 2026-12-28 and 2026-12-30)
Purpose: Outlines motivations and outcomes for each phase
Read when: Planning/scoping features and touching business logic
File location: @agentDocs/DEVELOPMENT_PHASES.md

### Current status
Purpose: Timeline of all features currently present in the application
Read when: Checking for existence of a feature in the application or when current feature status is needed to inform decision making
File location: @agentDocs/CURRENT_STATUS.md

### Todo list
Purpose: Contains current feature queues. Updated whenever a new feature is thought about. The line items here will usually be vaguely worded.
Read/write when: Working on a new feature or when the requirement for a feature comes up and needs to be added to the backlog
File location: @agentDocs/TODO.md

### Feature plans
Purpose: One file per feature in development, holding its settled decisions, open questions and the rules to update when it lands. TODO stays a lean list of features; its item for a feature in development points to the plan instead of describing it
Read/write when: Planning or building a feature. Create the plan when a feature's design starts, and point to it from every TODO mention until the feature is built
File location: plans/ (repo root)

### Database design
Purpose: Documentation of DB design, tables, rows etc
Read when: Working on anything manipulating data which does not have an existing DB layer method or to understand how the DB functions work.
File location: @agentDocs/DATABASE_DESIGN.md

### Release notes
Purpose: What each released phase shipped, and its known limitations, written for the user rather than as a code changelog. One file per release
Read/write when: Closing out a phase, or checking what a past release included
File location: docs/releaseNotes/

### Sample data in app
Purpose: There is one allocated project in the DB for the agent to play around with called "Claude Playground". This file has details on how to use it
Read/write when: Testing features on the real app. Update "current contents" section when creating new test data.
File location: @agentDocs/SAMPLE_DATA.md

