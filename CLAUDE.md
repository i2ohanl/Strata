# Strata App Development guide for AI Agents

A single-user, local-first desktop calendar and task manager for one person's own use on Apple devices.
It is a native macOS app written in Swift and SwiftUI, with a local SQLite database (accessed through GRDB), built in Xcode.

The purpose and the business logic of the app can be found in @README.md. Only read when deciding business logic and understand core motivations while planning a feature. 

## Goals

1. Calendar shaped around how *this one person* actually plans, not a generalised product. When a design choice is between "general and flexible" and "specific and correct for this user", choose the latter.
2. The project is a learning vehicle toward AI engineering work. This does **not** mean bolting AI into the app early
These

## The Block model

1. **Everything is a block** with a `type` discriminator — uniform substance.
2. **Blocks contain other blocks** — containment via a parent pointer.

Every block is a row in the one `blocks` table. A block has a `type`, a `parent_id`, an ordered `children` array, and two JSON blobs: `time` and `content`. What varies between types lives in the blobs, never in extra columns or extra tables.

### Groups

Every type belongs to one of three groups. The group decides what a block carries and where it may live.

- **Calendar blocks** carry a `time` blob as well as `content`, and are what the calendar draws. A placed one has a date, a time and an IANA `timezone`; an unplaced one has only a date (and, where the type needs it, a length), with the time keys absent. Their parent is their project, or `NULL` if they have none, so the parent pointer doubles as project membership.
- **Content blocks** have `time` = `NULL`, only `content`. They live inside another block's tree — a project, a calendar block, or a content block that can hold others. A content block that holds others may hold only content blocks, never calendar blocks.
- **Containers** have no `time` and sit at the top level (`parent_id` = `NULL`). They can hold any type, and they are what a top-level calendar block belongs to.

If more details are needed about the specifics of the groups, they can be found in @agentDocs/BLOCK_SPECIFICS.md. If a new type is added, the details for that type needs to be added to this file to keep it up to date.

More details about the block structure are also present in the above file. This includes the following rules:
- Parenting (block containment)
- Color derivation
- Archival
- Overlaps
- Time storage

### Where the types are defined

The list of types is in the code, not here, so this file changes only when a group is added:

- `BlockType` (`Models/Blocks/BlockType.swift`) is the registry. The `type` column is free text with no DB `CHECK`; an unknown type is rejected when a row is decoded. `hasTime` and `isContentBlock` say which group a type is in.
- `BlockKind` is the union of types, one case per type, carrying exactly that type's blobs.
- Each type's `time` and `content` shapes are in `BlockTime.swift` and `BlockContent.swift`.

Adding a type is a code change and never a table rebuild: a case in `BlockType` and `BlockKind`, its shapes, and its encoding in `BlockRecord`.

## Coding Preferences
Always stick to this whenever writing code

- **One step at a time**. Do not jump ahead to solutions. Do not produce multi-section proposals, data models, or schemas unless explicitly asked for them. Ask questions and stay on the current step. Announce the currently implemented step post completion and the upcoming step before working on it
- **Features are defined before data models are designed**
- **Decisions are made deliberately, with stated rationale, before implementation begins.** If a decision hasn't been made yet, say so and ask; don't pick one silently and build on it.
- **Commits are made by the author, never by the agent.** Do not run `git commit`, `git add`, `git push`, or `git commit --amend`. Leave finished work in the working tree and describe what changed; staging, the commit, and its message are done by hand. Approval to *do* a step is not approval to commit it — this holds even when the work is finished and verified.

Further coding standards (including color tiers for views) and file layouts are present in @agentDocs/CODING_STANDARDS.md. Always read this before coding

## Supporting files

These are supporting files for decision making. All files are present in the @agentDocs folder. Only read relevant files based on their descriptions

### Development phases
Current phase: V0 - Proof of Concept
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

### Database design
Purpose: Documentation of DB design, tables, rows etc
Read when: Working on anything manipulating data which does not have an existing DB layer method or to understand how the DB functions work.
File location: @agentDocs/DATABASE_DESIGN.md

### Sample data in app
Purpose: There is one allocated project in the DB for the agent to play around with called "Claude's playground". This file has details on how to use it
Read/write when: Testing features on the real app. Update "current contents" section when creating new test data.
File location: @agentDocs/SAMPLE_DATA.md


<!--

<!-- # Design instructions

What the app is, what it solves and its concepts (blocks, the eight types, how they behave) are described for a general reader in `README.md`. These are the instructions that follow from them for anyone designing or building it.

- **Specific over general.** When a design choice is between "general and flexible" and "specific and correct for this user", choose the latter. The app is shaped around how one person plans, not a generalised product.
- **No AI in the app yet.** The AI engineering goal does not mean bolting AI into the app early. AI features are v3, and live in the separate FastAPI sidecar, never in the Swift app.
- **Sketches are not data.** Do not model them, do not add a table, do not add a block type. They live only in sketch-mode session state, are never persisted, and convert to events before they become rows. This is settled.
- **Everything is a block.** A new kind of thing in the app is a block with a `type`, stored in the one `blocks` table, not a table of its own. Containment is the parent pointer, never a separate structure.
- **The app never arbitrates between clouds and events.** It shows the tradeoff (an event sitting on a cloud) and the user decides. The one hard rule is that no two clouds overlap. -->

