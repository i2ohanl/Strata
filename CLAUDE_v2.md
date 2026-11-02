# Strata App Development guide for AI Agents

A single-user, local-first desktop calendar and task manager for one person's own use on Apple devices.
It is a native macOS app written in Swift and SwiftUI, with a local SQLite database (accessed through GRDB), built in Xcode.

The purpose and the business logic of the app can be found in @README.md 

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

### Where the types are defined

The list of types is in the code, not here, so this file changes only when a group is added:

- `BlockType` (`Models/Blocks/BlockType.swift`) is the registry. The `type` column is free text with no DB `CHECK`; an unknown type is rejected when a row is decoded. `hasTime` and `isContentBlock` say which group a type is in.
- `BlockKind` is the union of types, one case per type, carrying exactly that type's blobs.
- Each type's `time` and `content` shapes are in `BlockTime.swift` and `BlockContent.swift`.

Adding a type is a code change and never a table rebuild: a case in `BlockType` and `BlockKind`, its shapes, and its encoding in `BlockRecord`.


<!--

<!-- # Design instructions

What the app is, what it solves and its concepts (blocks, the eight types, how they behave) are described for a general reader in `README.md`. These are the instructions that follow from them for anyone designing or building it.

- **Specific over general.** When a design choice is between "general and flexible" and "specific and correct for this user", choose the latter. The app is shaped around how one person plans, not a generalised product.
- **No AI in the app yet.** The AI engineering goal does not mean bolting AI into the app early. AI features are v3, and live in the separate FastAPI sidecar, never in the Swift app.
- **Sketches are not data.** Do not model them, do not add a table, do not add a block type. They live only in sketch-mode session state, are never persisted, and convert to events before they become rows. This is settled.
- **Everything is a block.** A new kind of thing in the app is a block with a `type`, stored in the one `blocks` table, not a table of its own. Containment is the parent pointer, never a separate structure.
- **The app never arbitrates between clouds and events.** It shows the tradeoff (an event sitting on a cloud) and the user decides. The one hard rule is that no two clouds overlap. -->
