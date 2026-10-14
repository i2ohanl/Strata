//
//  NotificationPlannerTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct NotificationPlannerTests {
    private let owner = UUID()
    private let melbourne = TimeZoneID("Australia/Melbourne")!
    private let home = TimeZone(identifier: "Australia/Melbourne")!
    private let settings = BuiltInNotificationSettings()

    private func date(_ string: String) -> CalendarDate { CalendarDate(string)! }
    private func time(_ string: String) -> ClockTime { ClockTime(string)! }

    /// The moment `at` on `day` happens in `zone`.
    private func instant(_ day: String, _ at: String, in zone: String = "Australia/Melbourne") -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        let d = date(day), t = time(at)
        return calendar.date(from: DateComponents(
            year: d.year, month: d.month, day: d.day, hour: t.hour, minute: t.minute))!
    }

    private var now: Date { instant("2026-09-28", "14:00") }

    private func block(_ kind: BlockKind, archivedAt: Date? = nil) -> Block {
        Block(ownerID: owner, kind: kind, updatedAt: Date(), archivedAt: archivedAt)
    }

    private func event(_ title: String, _ day: String, _ at: String?, zone: TimeZoneID? = nil) -> Block {
        let eventTime: EventTime = if let at {
            .placed(startDate: date(day), startTime: time(at), endDate: date(day),
                    endTime: time("23:00"), timezone: zone ?? melbourne)
        } else {
            .unplaced(startDate: date(day), durationMinutes: 60)
        }
        return block(.event(eventTime, EventContent(title: title)))
    }

    private func task(_ title: String, _ day: String, _ at: String?, done: Bool = false) -> Block {
        let taskTime: TaskTime = if let at {
            .placed(date: date(day), time: time(at), timezone: melbourne)
        } else {
            .unplaced(date: date(day))
        }
        return block(.task(taskTime, TaskContent(title: title, done: done)))
    }

    private func plan(_ blocks: [Block], limit: Int = 60) -> [PlannedNotification] {
        NotificationPlanner.plan(blocks: blocks, now: now, settings: settings, homeZone: home, limit: limit)
    }

    @Test func placedEventFiresThirtyMinutesBeforeStart() {
        let block = event("Supervisor meeting", "2026-09-28", "17:00")
        let planned = plan([block])

        #expect(planned == [PlannedNotification(
            id: block.id, fireDate: instant("2026-09-28", "16:30"),
            title: "Supervisor meeting", body: "Starts in 30 min")])
    }

    @Test func placedTaskFiresThirtyMinutesBeforeItsTime() {
        let block = task("Email ethics office", "2026-09-28", "17:00")
        let planned = plan([block])

        #expect(planned.first?.fireDate == instant("2026-09-28", "16:30"))
        #expect(planned.first?.body == "Due in 30 min")
    }

    @Test func untimedItemsFireAtEightOnTheirDay() {
        let untimedEvent = event("Read methods chapter", "2026-09-29", nil)
        let untimedTask = task("Ch. 1 draft", "2026-09-30", nil)
        let planned = plan([untimedTask, untimedEvent])

        #expect(planned.map(\.id) == [untimedEvent.id, untimedTask.id])
        #expect(planned.map(\.fireDate) == [instant("2026-09-29", "08:00"), instant("2026-09-30", "08:00")])
        #expect(planned.map(\.body) == ["Today", "Due today"])
    }

    @Test func pastReminderTimesAreSkipped() {
        // Now is 14:00. 14:20 starts in 20 min, so its 13:50 reminder is past.
        let tooLate = event("Too late", "2026-09-28", "14:20")
        let todayUntimed = task("Untimed today", "2026-09-28", nil)
        let yesterday = event("Yesterday", "2026-09-27", "17:00")

        #expect(plan([tooLate, todayUntimed, yesterday]).isEmpty)
    }

    @Test func aReminderExactlyNowIsSkipped() {
        #expect(plan([event("Edge", "2026-09-28", "14:30")]).isEmpty)
    }

    @Test func doneTasksAreSkipped() {
        #expect(plan([task("Done", "2026-09-28", "17:00", done: true)]).isEmpty)
    }

    @Test func archivedBlocksAreSkipped() {
        let archived = block(.event(
            .placed(startDate: date("2026-09-28"), startTime: time("17:00"),
                    endDate: date("2026-09-28"), endTime: time("18:00"), timezone: melbourne),
            EventContent(title: "Archived")), archivedAt: Date())
        #expect(plan([archived]).isEmpty)
    }

    @Test func cloudsAndContentBlocksAreSkipped() {
        let cloud = block(.cloud(
            CloudTime(startDate: date("2026-09-29"), startTime: time("13:00"),
                      endDate: date("2026-09-29"), endTime: time("17:00"), timezone: melbourne),
            CloudContent(title: "Writing time")))
        let todo = block(.todo(TodoContent(text: "x")))
        #expect(plan([cloud, todo]).isEmpty)
    }

    @Test func aPlacedBlockIsReadInItsOwnZone() {
        let tokyo = TimeZoneID("Asia/Tokyo")!
        let planned = plan([event("Call", "2026-09-29", "09:00", zone: tokyo)])

        #expect(planned.first?.fireDate == instant("2026-09-29", "08:30", in: "Asia/Tokyo"))
    }

    @Test func aBlockWithAnUnknownZoneFallsBackToTheHomeZone() {
        let retired = try! JSONDecoder().decode(TimeZoneID.self, from: Data("\"Nowhere/Land\"".utf8))
        let planned = plan([event("Call", "2026-09-29", "09:00", zone: retired)])

        #expect(planned.first?.fireDate == instant("2026-09-29", "08:30"))
    }

    @Test func untimedReminderIsReadInTheHomeZone() {
        let sydney = TimeZone(identifier: "Australia/Perth")!
        let planned = NotificationPlanner.plan(
            blocks: [task("T", "2026-09-30", nil)], now: now, settings: settings, homeZone: sydney)

        #expect(planned.first?.fireDate == instant("2026-09-30", "08:00", in: "Australia/Perth"))
    }

    @Test func leadTimeAcrossADaylightSavingChangeFollowsTheClock() {
        // Melbourne clocks go forward at 02:00 on 2026-10-04, so 02:45 that day
        // doesn't exist. The reminder is 30 real minutes before the 03:15 start
        // (01:45 on the old clock), not a wall-clock 02:45.
        let planned = plan([event("Early", "2026-10-04", "03:15")])

        #expect(planned.first?.fireDate == instant("2026-10-04", "03:15").addingTimeInterval(-30 * 60))
    }

    @Test func resultIsSortedByFireTimeAndCappedAtTheLimit() {
        let blocks = [
            event("c", "2026-09-30", "10:00"),
            event("a", "2026-09-28", "17:00"),
            event("b", "2026-09-29", "10:00"),
        ]
        let planned = plan(blocks, limit: 2)

        #expect(planned.map(\.title) == ["a", "b"])
    }

    @Test func blankTitlesGetAPlaceholder() {
        let planned = plan([event("", "2026-09-28", "17:00"), task("", "2026-09-28", "18:00")])

        #expect(planned.map(\.title) == ["Untitled event", "Untitled task"])
    }

    @Test func leadTimeWordingFollowsTheRule() {
        struct Fixed: NotificationSettings {
            let lead: Int
            func rule(for block: Block) -> ReminderRule {
                ReminderRule(isEnabled: true, untimedAt: ClockTime(hour: 8, minute: 0)!, leadMinutes: lead)
            }
        }
        func body(_ lead: Int) -> String? {
            NotificationPlanner.plan(
                blocks: [event("E", "2026-09-29", "17:00")], now: now,
                settings: Fixed(lead: lead), homeZone: home).first?.body
        }

        #expect(body(0) == "Starts now")
        #expect(body(10) == "Starts in 10 min")
        #expect(body(60) == "Starts in 1 h")
        #expect(body(90) == "Starts in 90 min")
    }
}
