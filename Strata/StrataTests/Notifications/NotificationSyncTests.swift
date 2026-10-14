//
//  NotificationSyncTests.swift
//  StrataTests
//

import Foundation
import GRDB
import Testing
@testable import Strata

@MainActor
struct NotificationSyncTests {
    private let db: AppDatabase
    private let center = FakeNotificationCenter()
    private let sync: NotificationSync
    private let owner: UUID
    private let zone = TimeZoneID("Australia/Melbourne")!

    /// 2026-09-28 14:00 in Melbourne.
    private nonisolated static let now: Date = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Australia/Melbourne")!
        return calendar.date(from: DateComponents(year: 2026, month: 9, day: 28, hour: 14))!
    }()

    init() throws {
        db = try AppDatabase.inMemory()
        owner = try db.ownerID()
        try db.dbQueue.write { try $0.execute(sql: "UPDATE settings SET value = 'Australia/Melbourne' WHERE key = 'home_zone'") }
        sync = NotificationSync(
            database: db, scheduler: NotificationScheduler(center: center),
            now: { Self.now })
    }

    private func insert(_ kind: BlockKind) throws -> Block {
        let block = Block(ownerID: owner, kind: kind, updatedAt: .nowForStorage)
        try db.dbQueue.write { try BlockRecord(block).insert($0) }
        return block
    }

    private func event(_ title: String, at start: String = "17:00") throws -> Block {
        try insert(.event(
            .placed(startDate: CalendarDate("2026-09-28")!, startTime: ClockTime(start)!,
                    endDate: CalendarDate("2026-09-28")!, endTime: ClockTime("23:00")!, timezone: zone),
            EventContent(title: title)))
    }

    /// Expects `condition` to come true within two seconds.
    private func expectEventually(
        _ condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async {
        for _ in 0..<200 {
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        #expect(condition(), sourceLocation: sourceLocation)
    }

    @Test func schedulesAnExistingEventWhenStarted() async throws {
        let block = try event("Supervisor meeting")

        sync.start()
        defer { sync.stop() }

        await expectEventually { center.pending[block.id] != nil }
        #expect(center.pending[block.id]?.title == "Supervisor meeting")
    }

    @Test func schedulesAnEventCreatedWhileRunning() async throws {
        sync.start()
        defer { sync.stop() }
        await expectEventually { center.removeAllCount >= 1 }

        let block = try event("New one")

        await expectEventually { center.pending[block.id] != nil }
    }

    @Test func cancelsWhenTheBlockIsDeleted() async throws {
        let block = try event("Doomed")
        sync.start()
        defer { sync.stop() }
        await expectEventually { center.pending[block.id] != nil }

        try await db.dbQueue.write { try $0.execute(sql: "DELETE FROM blocks WHERE id = ?", arguments: [block.id.uuidString]) }

        await expectEventually { center.pending.isEmpty }
    }

    @Test func movesTheNotificationWhenTheTimeChanges() async throws {
        let block = try event("Moving", at: "17:00")
        sync.start()
        defer { sync.stop() }
        await expectEventually { center.pending[block.id] != nil }
        let before = center.pending[block.id]?.fireDate

        try await db.dbQueue.write { db in
            var record = try BlockRecord.fetchOne(db, key: block.id.uuidString)!
            record.time = record.time!.replacingOccurrences(of: "17:00", with: "18:00")
            try record.update(db)
        }

        await expectEventually { center.pending[block.id]?.fireDate == before?.addingTimeInterval(3600) }
    }

    @Test func aWriteThatChangesNoReminderDoesNoWork() async throws {
        _ = try event("Steady")
        sync.start()
        defer { sync.stop() }
        await expectEventually { center.removeAllCount == 1 }

        // Typing in a note, then a sentinel change we do expect to be seen.
        let note = try insert(.note(NoteContent(title: "n")))
        try await db.dbQueue.write { try $0.execute(sql: "UPDATE blocks SET content = ? WHERE id = ?",
                                              arguments: [#"{"title":"typed"}"#, note.id.uuidString]) }
        let sentinel = try event("Sentinel", at: "19:00")
        await expectEventually { center.pending[sentinel.id] != nil }

        // One initial plan, one for the sentinel — none for the note.
        #expect(center.removeAllCount == 2)
    }

    @Test func refreshPlansFromWhatIsStored() async throws {
        let block = try event("Refreshed")

        await sync.refresh()

        #expect(center.pending[block.id] != nil)
    }
}
