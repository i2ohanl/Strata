//
//  DayOverviewLayoutTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct DayOverviewLayoutTests {
    private let today = "2026-12-28"

    private func layout(_ blocks: [Block]) -> DayOverviewLayout {
        DayOverviewLayout(blocks: blocks, on: CalendarDate(today)!)
    }

    @Test func listsUntimedEventsThenUntimedTasks() {
        let list = layout([
            taskBlock("Tickets", today),
            untimedEventBlock("Reading", today),
            eventBlock("Meeting", today, "10:00", today, "11:00"),
        ]).list
        #expect(titles(of: list.untimed) == ["Reading", "Tickets"])
        #expect(titles(of: list.timed) == ["Meeting"])
    }

    @Test func listsEveryTypeTogetherInTimeOrder() {
        let list = layout([
            taskBlock("Email", today, "17:00"),
            eventBlock("Meeting", today, "10:00", today, "11:00"),
            cloudBlock("Writing", today, "09:00", "12:00"),
            taskBlock("Call", today, "09:30"),
        ]).list
        #expect(titles(of: list.timed) == ["Writing", "Call", "Meeting", "Email"])
    }

    @Test func listsAnEventCarriedOverFromYesterdayFirst() {
        let list = layout([
            eventBlock("Midnight", today, "00:00", today, "01:00"),
            eventBlock("Overnight", "2026-12-27", "22:00", today, "05:00"),
        ]).list
        #expect(titles(of: list.timed) == ["Overnight", "Midnight"])
    }

    @Test func chartsACarriedOverEventFromTheTopOfTheDay() {
        let chart = layout([eventBlock("Overnight", "2026-12-27", "22:00", today, "05:00")]).chart
        #expect(chart.events.map(\.drawnMinutes) == [0..<300])
    }

    @Test func chartsACloudBehindAnEventAtFullWidth() {
        let chart = layout([
            cloudBlock("Writing", today, "09:00", "12:00"),
            eventBlock("Meeting", today, "10:00", today, "11:00"),
        ]).chart
        #expect(chart.clouds.map(\.columnCount) == [1])
        #expect(chart.events.map(\.columnCount) == [1])
    }

    @Test func chartsOverlappingEventsSideBySide() {
        let chart = layout([
            eventBlock("Seminar", today, "14:00", today, "16:00"),
            eventBlock("Figures", today, "15:00", today, "16:30"),
        ]).chart
        #expect(chart.events.map(\.column) == [0, 1])
        #expect(chart.events.allSatisfy { $0.columnCount == 2 })
    }

    @Test func aTaskDoesNotNarrowTheEventItFallsIn() {
        let chart = layout([
            eventBlock("Seminar", today, "14:00", today, "16:00"),
            taskBlock("Call", today, "15:00"),
        ]).chart
        #expect(chart.events.map(\.columnCount) == [1])
        #expect(titles(of: chart.tasks) == ["Call"])
    }

    @Test func chartsWhatTheColourViewHides() {
        let chart = layout([
            eventBlock("Run", today, "06:00", today, "07:00"),
            taskBlock("Pack", today, "23:50"),
        ]).chart
        #expect(chart.events.map(\.drawnMinutes) == [360..<420])
        #expect(titles(of: chart.tasks) == ["Pack"])
    }

    @Test func leavesUntimedThingsOffTheChart() {
        let chart = layout([untimedEventBlock("Reading", today), taskBlock("Tickets", today)]).chart
        #expect(chart == DayOverviewLayout.Chart(clouds: [], events: [], tasks: []))
    }

    @Test func aDayWithOnlyUntimedThingsIsNotEmpty() {
        #expect(!layout([taskBlock("Tickets", today)]).list.isEmpty)
    }

    @Test func leavesOutOtherDays() {
        let layout = layout([
            eventBlock("Tomorrow", "2026-12-29", "10:00", "2026-12-29", "11:00"),
            eventBlock("Ended at midnight", "2026-12-27", "22:00", today, "00:00"),
            taskBlock("Yesterday", "2026-12-27"),
        ])
        #expect(layout.list.isEmpty)
        #expect(layout.chart == DayOverviewLayout.Chart(clouds: [], events: [], tasks: []))
    }
}
