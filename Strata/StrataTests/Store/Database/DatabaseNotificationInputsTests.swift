//
//  DatabaseNotificationInputsTests.swift
//  StrataTests
//

import Foundation
import GRDB
import Testing
@testable import Strata

struct DatabaseNotificationInputsTests {
    private let db: AppDatabase
    private let owner: UUID
    private let zone = TimeZoneID("Australia/Melbourne")!
    private let from = CalendarDate("2026-09-27")!

    init() throws {
        db = try AppDatabase.inMemory()
        owner = try db.ownerID()
    }

    private func date(_ s: String) -> CalendarDate { CalendarDate(s)! }
    private func time(_ s: String) -> ClockTime { ClockTime(s)! }

    @discardableResult
    private func insert(_ kind: BlockKind, parent: UUID? = nil, archived: Bool = false,
                        deleted: Bool = false) throws -> Block {
        let block = Block(ownerID: owner, parentID: parent, kind: kind, updatedAt: .nowForStorage,
                          deletedAt: deleted ? .nowForStorage : nil,
                          archivedAt: archived ? .nowForStorage : nil)
        try db.dbQueue.write { try BlockRecord(block).insert($0) }
        return block
    }

    private func event(_ day: String, parent: UUID? = nil, archived: Bool = false,
                       deleted: Bool = false) throws -> Block {
        try insert(.event(.placed(startDate: date(day), startTime: time("10:00"), endDate: date(day),
                                  endTime: time("11:00"), timezone: zone), EventContent(title: "e")),
                   parent: parent, archived: archived, deleted: deleted)
    }

    private func task(_ day: String, parent: UUID? = nil) throws -> Block {
        try insert(.task(.unplaced(date: date(day)), TaskContent(title: "t")), parent: parent)
    }

    private func project(archived: Bool = false) throws -> Block {
        try insert(.project(ProjectContent(title: "p")), archived: archived)
    }

    private func fetched() throws -> Set<UUID> {
        Set(try db.dbQueue.read { try $0.notificationInputs(startingFrom: from) }.blocks.map(\.id))
    }

    @Test func returnsEventsAndTasksFromTheDateOn() throws {
        let onDay = try event("2026-09-27")
        let later = try task("2026-10-30")
        try _ = event("2026-09-26")
        try _ = task("2026-01-01")

        #expect(try fetched() == [onDay.id, later.id])
    }

    @Test func leavesOutCloudsAndContentBlocks() throws {
        let kept = try event("2026-09-28")
        try insert(.cloud(
            CloudTime(startDate: date("2026-09-28"), startTime: time("09:00"),
                      endDate: date("2026-09-28"), endTime: time("17:00"), timezone: zone),
            CloudContent(title: "c")))
        try insert(.todo(TodoContent(text: "x")))

        #expect(try fetched() == [kept.id])
    }

    @Test func leavesOutADeletedBlock() throws {
        try _ = event("2026-09-28", deleted: true)

        #expect(try fetched().isEmpty)
    }

    @Test func leavesOutABlockArchivedItselfOrThroughAnyAncestor() throws {
        let live = try project()
        let archivedProject = try project(archived: true)
        let note = try insert(.note(NoteContent(title: "n")), parent: archivedProject.id)

        let kept = try event("2026-09-28", parent: live.id)
        try _ = event("2026-09-28", parent: archivedProject.id)
        try _ = event("2026-09-28", parent: note.id)
        try _ = event("2026-09-28", archived: true)

        #expect(try fetched() == [kept.id])
    }

    @Test func unarchivingBringsBlocksBack() throws {
        let project = try project(archived: true)
        let block = try event("2026-09-28", parent: project.id)
        #expect(try fetched().isEmpty)

        try db.dbQueue.write { try $0.execute(sql: "UPDATE blocks SET archived_at = NULL WHERE id = ?",
                                              arguments: [project.id.uuidString]) }

        #expect(try fetched() == [block.id])
    }

    @Test func blocksRoundTripUnchanged() throws {
        let block = try event("2026-09-28")

        let inputs = try db.dbQueue.read { try $0.notificationInputs(startingFrom: from) }

        #expect(inputs.blocks == [block])
    }

    @Test func readsTheHomeZoneFromSettings() throws {
        try db.dbQueue.write { try $0.execute(sql: "UPDATE settings SET value = 'Asia/Tokyo' WHERE key = 'home_zone'") }

        let inputs = try db.dbQueue.read { try $0.notificationInputs(startingFrom: from) }

        #expect(inputs.homeZone == TimeZone(identifier: "Asia/Tokyo"))
    }

    @Test func anUnknownHomeZoneFallsBackToTheCurrentOne() throws {
        try db.dbQueue.write { try $0.execute(sql: "UPDATE settings SET value = 'Nowhere/Land' WHERE key = 'home_zone'") }

        let inputs = try db.dbQueue.read { try $0.notificationInputs(startingFrom: from) }

        #expect(inputs.homeZone == .current)
    }
}
