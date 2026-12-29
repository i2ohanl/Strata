# Development Phases

This document highlights the development phases and what are the outcomes of each phase. While in a specific phase, the features and code must be strictly developed to fit in the scope of that phase

### Phase v0: Proof of Concept
Motivation: Early build with a MVP. No other motivations
Goals: Get MVP and use it to find UX issues

### Phase v1: Local only
Motivation: Have a usable local first desktop application ready that can be used in day to day application as a well functioning calendar and organisation app. No complications of multiple users, session syncing and network connections to cloud servers. Foundation designed with future phases in mind

- SQLite on disk, all operations standalone. No users, no auth, no network. 
- A single constant owner_id is generated once and stored in settings, so it becomes the real first user when sync arrives.
- Concept of users added for ease of addition of multiple users / cross platform support in the future

Outcome: Additional to v0: Must include calendar view, must include polished user experience.

Releases within v1 are numbered 0.x until the outcome above is met:
- v0.1 (released 2026-12-28): areas, streaks and creating items from the month view. Release notes: `docs/releaseNotes/v0.1.md`
- v0.1.1 (released 2026-12-30): redesigned create and edit dialogs, and the day overview. Release notes: `docs/releaseNotes/v0.1.1.md`

### Phase v2: Cloud sync + Cross device
Motivation: To be able to access calendar data remotely (on mobile) done with free 7-day application and/or web interface. 

- Why updated_at and a per-block IANA timezone name are stored from day pne. They are load-bearing for sync and cannot be reconstructed retroactively. 
- The deleted_at column is kept in the schema too, but v1 never writes it: deletes are hard, because with no other device there is nothing to tell about a deletion. Two read paths still filter on it (Database.reminderInputs and ReminderPlanner), and deleteSubtree sweeps up any row that carries one; with nothing writing it, all three are inert. v2 sync will bring tombstones back, with a reaper, when a deletion has to reach another device.

Outcomes: Data should be available across multiple devices with a login.Should handle syncing on network connection with a cloud database. Should handle hard deletes.

### Phase v3: AI Featurs
Motivation: AI sidecar running on FAST API to assist with tasks. WORK IN PROGRESS
