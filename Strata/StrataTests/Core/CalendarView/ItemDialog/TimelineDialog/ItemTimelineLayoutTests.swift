//
//  ItemTimelineLayoutTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct ItemTimelineLayoutTests {
    private let day = CalendarDate("2026-12-28")!
    private let zone = TimeZoneID("Australia/Melbourne")!

    private func minute(_ time: String, on date: CalendarDate? = nil) -> Int {
        (date ?? day).minutesSinceEpoch(at: ClockTime(time)!)
    }

    private func event(_ start: String, _ end: String, title: String = "Event", on date: CalendarDate? = nil,
                       through lastDay: CalendarDate? = nil) -> Block {
        let date = date ?? day
        return Block(ownerID: UUID(), payload: .event(
            .placed(startDate: date, startTime: ClockTime(start)!, endDate: lastDay ?? date, endTime: ClockTime(end)!,
                    timezone: zone), EventContent(title: title)), updatedAt: Date())
    }

    private func task(_ time: String?, on date: CalendarDate? = nil) -> Block {
        let date = date ?? day
        return Block(ownerID: UUID(), payload: .task(
            time.map { .placed(date: date, time: ClockTime($0)!, timezone: zone) } ?? .unplaced(date: date),
            TaskContent(title: "Task")), updatedAt: Date())
    }

    private func draft(_ start: String?, _ end: String? = nil, through lastDay: CalendarDate? = nil,
                       type: CalendarItemDraft.ItemType = .event) -> CalendarItemDraft {
        var draft = CalendarItemDraft(type: type, projectID: UUID(), on: day)
        draft.startTime = start.map { ClockTime($0)! }
        draft.dueTime = draft.startTime
        draft.endDate = lastDay ?? day
        draft.endTime = end.map { ClockTime($0)! }
        return draft
    }

    private func layout(_ draft: CalendarItemDraft) -> ItemTimelineLayout { layout([], draft) }

    private func layout(_ blocks: [Block], _ draft: CalendarItemDraft) -> ItemTimelineLayout {
        ItemTimelineLayout(blocks: blocks, draft: draft, height: 500)
    }

    // MARK: - The scale

    @Test func theStartIsLevelWithTheBandAndAnHourAsTall() {
        let layout = self.layout(draft("14:00", "15:00"))
        #expect(layout.y(minute("14:00")) == 92)
        #expect(layout.y(minute("15:00")) == 164)
        #expect(layout.itemHeight == 72)
        #expect(layout.marks.first == minute("14:00"))
        #expect(layout.marks.last == minute("19:00"))
    }

    @Test func aShortItemIsDrawnAtHalfAnHour() {
        #expect(layout(draft("14:00", "14:10")).itemHeight == 36)
        #expect(layout(draft("14:00", "14:45")).itemHeight == 54)
    }

    @Test func theHoursRunPastMidnight() {
        let next = day.adding(days: 1)
        let layout = self.layout([event("23:00", "02:00", through: next)], draft("22:00", "02:00", through: next))
        #expect(layout.scale == .hours)
        #expect(layout.itemHeight == 288)
        #expect(layout.marks.contains(minute("00:00", on: next)))
        #expect(layout.spans.map(\.showsTitle) == [true, false])
    }

    @Test func aDayOrMoreIsDrawnAgainstDays() {
        let last = day.adding(days: 2)
        let layout = self.layout(draft("14:00", "11:00", through: last))
        #expect(layout.scale == .days)
        #expect(layout.itemHeight == 135)
        #expect(layout.marks.first == minute("00:00"))
        #expect(abs(layout.y(minute("00:00")) - 50) < 0.001)
        #expect(self.layout(draft("14:00", "13:59", through: day.adding(days: 1))).scale == .hours)
    }

    @Test func theDayUnderWayIsNamedWhenItsMidnightIsAboveTheHeader() {
        let layout = self.layout(draft("23:00", "23:00", through: day.adding(days: 1)))
        #expect(layout.marks.first == minute("00:00"))
        #expect(layout.y(minute("00:00")) < layout.clockTop)
    }

    @Test func anItemWithNoLengthYetHasNoHeight() {
        #expect(layout(draft("14:00")).itemHeight == nil)
        #expect(layout(draft("14:00", "13:00")).itemHeight == nil)
        #expect(layout(draft("14:00", type: .task)).itemHeight == nil)
    }

    // MARK: - Overlaps

    @Test func theItemMakesRoomOnlyForWhatItOverlaps() {
        #expect(layout([event("15:00", "16:00")], draft("14:00", "15:00")).itemLeading == 56)

        let layout = self.layout([event("13:30", "14:45"), event("16:00", "17:00")], draft("14:00", "15:00"))
        #expect(layout.itemLeading == 144)
        #expect(layout.spans.map(\.isBesideItem) == [true, false])
        #expect(layout.spans.map(\.showsTitle) == [true, true])
        #expect(layout.unnamedOverlaps.isEmpty)
    }

    @Test func severalAtOnceAreNamedApart() {
        let first = event("13:30", "15:00", title: "Reading group"), second = event("14:15", "16:00", title: "Lab")
        let layout = self.layout([second, first], draft("14:00", "15:00"))
        #expect(layout.spans.map(\.columnCount) == [2, 2])
        #expect(layout.spans.map(\.showsTitle) == [false, false])
        #expect(layout.unnamedOverlaps.map(\.id) == [first.id, second.id])
    }

    @Test func somethingBesideAnOverlapMovesWithItButIsNotNamedAsOne() {
        let overlap = event("13:00", "14:30"), neighbour = event("13:00", "13:45")
        let layout = self.layout([overlap, neighbour], draft("14:00", "15:00"))
        #expect(layout.spans.map(\.isBesideItem) == [true, true])
        #expect(layout.unnamedOverlaps.map(\.id) == [overlap.id])
    }

    @Test func aTaskInsideTheItemShowsBesideIt() {
        let layout = self.layout([task("14:30"), task("16:00")], draft("14:00", "15:00"))
        #expect(layout.itemLeading == 144)
        #expect(layout.tasks.map(\.isBesideItem) == [true, false])
    }

    @Test func aTaskMakesNoRoomAndNarrowsNothing() {
        let layout = self.layout([event("14:00", "15:00"), task("14:30")], draft("14:00", type: .task))
        #expect(layout.itemLeading == 56)
        #expect(layout.spans.map(\.columnCount) == [1])
    }

    // MARK: - Names on the days scale

    @Test func daysNameOnlyWhatIsClearOfTheItemAndOfOtherNames() {
        let last = day.adding(days: 1), after = day.adding(days: 3)
        let inside = event("17:00", "18:00")
        let named = event("09:00", "10:00", on: after), crowded = task("10:00", on: after)
        let layout = self.layout([inside, named, crowded], draft("14:00", "15:00", through: last))
        #expect(layout.spans.map(\.showsTitle) == [false, true])
        #expect(layout.tasks.map(\.showsTitle) == [false])
    }

    // MARK: - No time

    @Test func withNoTimeTheMorningSitsUnderTheBand() {
        var draft = draft("14:00", "15:00")
        draft.isTimed = false
        let layout = self.layout(draft)
        #expect(layout.y(minute("08:00")) == 198)
        #expect(layout.itemLeading == 56)
    }

    @Test func untimedItemsAreListedApart() {
        let untimed = task(nil)
        #expect(ItemTimelineLayout.untimed([event("08:00", "09:00"), untimed], on: day).map(\.id) == [untimed.id])
    }
}
