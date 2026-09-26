//
//  BlockTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

/// Decodes the encoded form back into a plain dictionary, so tests can assert
/// on which keys are present — §4's placed/unplaced distinction is carried by
/// key presence alone, with no discriminator to check.
private func encodedKeys(_ value: some Encodable) throws -> Set<String> {
    let data = try JSONEncoder().encode(value)
    let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
    return Set(try #require(object).keys)
}

struct EventTimeTests {

    /// The exact blob shape §5 specifies.
    @Test func decodesThePlacedStorageForm() throws {
        let json = """
            {
                "start_date": "2026-09-14",
                "start_time": "10:00",
                "end_date":   "2026-09-14",
                "end_time":   "11:30",
                "timezone":   "Australia/Melbourne"
            }
            """

        let time = try JSONDecoder().decode(EventTime.self, from: Data(json.utf8))

        guard case let .placed(startDate, startTime, endDate, endTime, timezone) = time else {
            Issue.record("expected a placed event, got \(time)")
            return
        }

        #expect(startDate.description == "2026-09-14")
        #expect(startTime.description == "10:00")
        #expect(endDate.description == "2026-09-14")
        #expect(endTime.description == "11:30")
        #expect(timezone.identifier == "Australia/Melbourne")
    }

    /// §4: unplaced means the time keys are *absent*, not null.
    @Test func decodesTheUnplacedStorageForm() throws {
        let json = #"{ "start_date": "2026-09-14", "duration": 90 }"#

        let time = try JSONDecoder().decode(EventTime.self, from: Data(json.utf8))

        #expect(time == .unplaced(
            startDate: try #require(CalendarDate("2026-09-14")),
            durationMinutes: 90))
        #expect(!time.isPlaced)
    }

    @Test func placedRoundTripsUnchanged() throws {
        let time = EventTime.placed(
            startDate: try #require(CalendarDate("2026-09-14")),
            startTime: try #require(ClockTime("10:00")),
            endDate: try #require(CalendarDate("2026-09-14")),
            endTime: try #require(ClockTime("11:30")),
            timezone: try #require(TimeZoneID("Australia/Melbourne")))

        let data = try JSONEncoder().encode(time)
        #expect(try JSONDecoder().decode(EventTime.self, from: data) == time)
        #expect(try encodedKeys(time) ==
                ["start_date", "start_time", "end_date", "end_time", "timezone"])
    }

    @Test func unplacedWritesNoTimeKeys() throws {
        let time = EventTime.unplaced(
            startDate: try #require(CalendarDate("2026-09-14")),
            durationMinutes: 90)

        #expect(try encodedKeys(time) == ["start_date", "duration"])
        let data = try JSONEncoder().encode(time)
        #expect(try JSONDecoder().decode(EventTime.self, from: data) == time)
    }

    @Test func startDateIsAvailableWhicheverCase() throws {
        let expected = try #require(CalendarDate("2026-09-14"))

        let placed = EventTime.placed(
            startDate: expected,
            startTime: try #require(ClockTime("10:00")),
            endDate: expected,
            endTime: try #require(ClockTime("11:30")),
            timezone: try #require(TimeZoneID("Australia/Melbourne")))

        #expect(placed.startDate == expected)
        #expect(EventTime.unplaced(startDate: expected, durationMinutes: 30).startDate == expected)
    }

    @Test func placedRequiresEveryTimeKey() {
        let json = #"{ "start_date": "2026-09-14", "start_time": "10:00" }"#
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(EventTime.self, from: Data(json.utf8))
        }
    }
}

struct TaskTimeTests {

    @Test func decodesThePlacedStorageForm() throws {
        let json = #"{ "date": "2026-09-14", "time": "10:00", "timezone": "Australia/Melbourne" }"#

        let time = try JSONDecoder().decode(TaskTime.self, from: Data(json.utf8))

        #expect(time == .placed(
            date: try #require(CalendarDate("2026-09-14")),
            time: try #require(ClockTime("10:00")),
            timezone: try #require(TimeZoneID("Australia/Melbourne"))))
        #expect(time.isPlaced)
    }

    @Test func decodesTheUnplacedStorageForm() throws {
        let json = #"{ "date": "2026-09-14" }"#

        let time = try JSONDecoder().decode(TaskTime.self, from: Data(json.utf8))

        #expect(time == .unplaced(date: try #require(CalendarDate("2026-09-14"))))
        #expect(!time.isPlaced)
    }

    @Test func unplacedWritesOnlyTheDate() throws {
        let time = TaskTime.unplaced(date: try #require(CalendarDate("2026-09-14")))

        #expect(try encodedKeys(time) == ["date"])
        let data = try JSONEncoder().encode(time)
        #expect(try JSONDecoder().decode(TaskTime.self, from: data) == time)
    }
}

struct CloudTimeTests {

    /// §4: clouds are always placed, so there is no unplaced form to decode.
    @Test func roundTripsThePlacedStorageForm() throws {
        let json = """
            {
                "start_date": "2026-09-14",
                "start_time": "09:00",
                "end_date":   "2026-09-14",
                "end_time":   "17:00",
                "timezone":   "Australia/Melbourne"
            }
            """

        let time = try JSONDecoder().decode(CloudTime.self, from: Data(json.utf8))

        #expect(time.startTime.description == "09:00")
        #expect(time.endTime.description == "17:00")
        #expect(try encodedKeys(time) ==
                ["start_date", "start_time", "end_date", "end_time", "timezone"])
    }
}

struct BlockTypeTests {

    @Test func coversAllEightTypes() {
        #expect(BlockType.allCases.count == 8)
        #expect(Set(BlockType.allCases.map(\.rawValue)) ==
                ["event", "task", "cloud", "note", "todo", "text", "header_2", "project"])
    }

    /// The registry replaces a DB CHECK — this is where an unknown type is
    /// caught (§5).
    @Test func rejectsAnUnknownTypeString() {
        #expect(BlockType(rawValue: "sketch") == nil)
        #expect(BlockType(rawValue: "") == nil)
    }

    @Test func onlyCalendarTypesHaveTime() {
        #expect(BlockType.allCases.filter(\.hasTime) == [.event, .task, .cloud])
    }

    @Test func onlyContentBlocksMayLiveInsideANote() {
        #expect(BlockType.allCases.filter(\.isContentBlock) == [.note, .todo, .text, .header2])
    }
}

struct BlockContentTests {

    @Test func todoAndTaskDefaultToNotDone() {
        #expect(TodoContent(text: "milk").done == false)
        #expect(TaskContent(title: "call the dentist").done == false)
    }

    @Test func optionalContentFieldsAreOmittedWhenUnset() throws {
        #expect(try encodedKeys(EventContent(title: "Standup")) == ["title"])
        #expect(try encodedKeys(NoteContent(title: "Reading")) == ["title"])
    }

    @Test func contentRoundTripsThroughJSON() throws {
        let content = EventContent(
            title: "Standup",
            color: "#3B82F6",
            description: "daily",
            location: "Zoom")

        let data = try JSONEncoder().encode(content)
        #expect(try JSONDecoder().decode(EventContent.self, from: data) == content)
    }
}

struct BlockTests {

    private func makeEvent() throws -> Block {
        Block(
            ownerID: UUID(),
            kind: .event(
                .unplaced(startDate: try #require(CalendarDate("2026-09-14")), durationMinutes: 30),
                EventContent(title: "Standup")),
            updatedAt: Date(timeIntervalSince1970: 0))
    }

    @Test func reportsItsTypeFromItsKind() throws {
        #expect(try makeEvent().type == .event)
        #expect(Block(ownerID: UUID(), kind: .todo(TodoContent(text: "milk")),
                      updatedAt: Date()).type == .todo)
    }

    @Test func isTopLevelAndLiveByDefault() throws {
        let block = try makeEvent()

        #expect(block.parentID == nil)
        #expect(block.children.isEmpty)
        #expect(block.deletedAt == nil)
        #expect(block.archivedAt == nil)
    }

    @Test func everyKindMapsToADistinctType() throws {
        let date = try #require(CalendarDate("2026-09-14"))
        let time = try #require(ClockTime("10:00"))
        let zone = try #require(TimeZoneID("Australia/Melbourne"))

        let kinds: [BlockKind] = [
            .event(.unplaced(startDate: date, durationMinutes: 30), EventContent(title: "e")),
            .task(.unplaced(date: date), TaskContent(title: "t")),
            .cloud(CloudTime(startDate: date, startTime: time, endDate: date,
                             endTime: time, timezone: zone), CloudContent(title: "c")),
            .note(NoteContent(title: "n")),
            .todo(TodoContent(text: "d")),
            .text(TextContent(text: "x")),
            .header2(Header2Content(text: "h")),
            .project(ProjectContent(title: "p")),
        ]

        #expect(Set(kinds.map(\.type)) == Set(BlockType.allCases))
    }
}
