//
//  BlockRecordTests.swift
//  StrataTests
//

import Foundation
import GRDB
import Testing
@testable import Strata

/// The row <-> `Block` translation, exercised through a real in-memory table
/// so the JSON it writes has also passed the schema's `json_valid` checks.
struct BlockRecordTests {

    private func roundTrip(_ block: Block) throws -> Block {
        let appDatabase = try AppDatabase.inMemory()
        try appDatabase.dbQueue.write { db in
            try BlockRecord(block).insert(db)
        }
        let record = try appDatabase.dbQueue.read { db in
            try #require(try BlockRecord.fetchOne(db, key: block.id.uuidString))
        }
        return try record.block()
    }

    @Test func projectRoundTrips() throws {
        let project = Block(
            ownerID: UUID(),
            payload: .project(ProjectContent(title: "Thesis", color: "#84e3c8", description: "PhD")),
            updatedAt: Date(timeIntervalSince1970: 1_700_000_000.123))

        let restored = try roundTrip(project)

        #expect(restored.id == project.id)
        #expect(restored.ownerID == project.ownerID)
        #expect(restored.payload == project.payload)
        #expect(restored.parentID == nil)
        #expect(restored.children.isEmpty)
        #expect(restored.deletedAt == nil)
        #expect(restored.archivedAt == nil)
    }

    /// Content blocks store SQL NULL in `time`, not an empty object (§5).
    @Test func projectWritesNullTime() throws {
        let record = try BlockRecord(Block(
            ownerID: UUID(),
            payload: .project(ProjectContent(title: "Thesis")),
            updatedAt: Date()))

        #expect(record.time == nil)
        #expect(record.type == "project")
    }

    @Test func placedEventRoundTripsWithParentAndChildren() throws {
        let parent = UUID()
        let child = UUID()
        let event = Block(
            ownerID: UUID(),
            parentID: nil,
            children: [child],
            payload: .event(
                .placed(
                    startDate: try #require(CalendarDate("2026-09-14")),
                    startTime: try #require(ClockTime("10:00")),
                    endDate: try #require(CalendarDate("2026-09-14")),
                    endTime: try #require(ClockTime("11:30")),
                    timezone: try #require(TimeZoneID("Australia/Melbourne"))),
                EventContent(title: "Standup", location: "Zoom")),
            updatedAt: Date(timeIntervalSince1970: 0),
            archivedAt: Date(timeIntervalSince1970: 5))

        // parent_id must reference a real row, so only children is exercised
        // through the table; parent_id is checked on the record alone.
        let restored = try roundTrip(event)
        #expect(restored.payload == event.payload)
        #expect(restored.children == [child])
        #expect(restored.archivedAt == Date(timeIntervalSince1970: 5))

        var withParent = event
        withParent.parentID = parent
        #expect(try BlockRecord(withParent).parentID == parent.uuidString)
    }

    /// §5: epoch milliseconds, so sub-millisecond precision is dropped on the
    /// way through and the restored date is the millisecond-rounded one.
    @Test func timestampsAreEpochMilliseconds() throws {
        let record = try BlockRecord(Block(
            ownerID: UUID(),
            payload: .todo(TodoContent(text: "milk")),
            updatedAt: Date(timeIntervalSince1970: 1.5)))

        #expect(record.updatedAt == 1500)
        #expect(try record.block().updatedAt == Date(timeIntervalSince1970: 1.5))
    }

    @Test(arguments: [
        BlockPayload.task(.unplaced(date: CalendarDate("2026-09-14")!), TaskContent(title: "t")),
        .note(NoteContent(title: "n")),
        .todo(TodoContent(text: "d", done: true)),
        .text(TextContent(text: "x")),
        .header2(Header2Content(text: "h")),
    ])
    func everyPayloadRoundTrips(payload: BlockPayload) throws {
        let block = Block(ownerID: UUID(), payload: payload, updatedAt: Date(timeIntervalSince1970: 0))
        #expect(try roundTrip(block).payload == payload)
    }

    /// A row as the schema alone would allow it — the schema cannot rule out
    /// an unknown type or a missing blob (§5), so the record must.
    private func rawRecord(type: String, content: String?) throws -> BlockRecord {
        try BlockRecord(row: Row([
            "id": UUID().uuidString, "owner_id": UUID().uuidString, "type": type,
            "parent_id": nil, "children": nil, "time": nil, "content": content,
            "updated_at": 0, "deleted_at": nil, "archived_at": nil,
        ]))
    }

    /// The registry, not a CHECK, is what rejects an unknown type (§5).
    @Test func rejectsAnUnknownType() throws {
        let record = try rawRecord(type: "sketch", content: "{}")

        #expect(throws: BlockRecordError.unknownType("sketch")) {
            try record.block()
        }
    }

    @Test func rejectsAMissingContentBlob() throws {
        let record = try rawRecord(type: "project", content: nil)

        #expect(throws: BlockRecordError.missingBlob("content", type: .project)) {
            try record.block()
        }
    }
}
