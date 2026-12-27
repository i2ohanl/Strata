//
//  DayOverviewLayout.swift
//  Strata
//

import Foundation

nonisolated struct DayOverviewLayout: Equatable {
    struct List: Equatable {
        let untimed: [BlockOnDay]
        /// Things carried over from an earlier day come first.
        let timed: [BlockOnDay]

        var isEmpty: Bool { untimed.isEmpty && timed.isEmpty }
    }

    /// Each type is laid out alone, so clouds sit behind events and tasks lie across them.
    struct Chart: Equatable {
        let clouds: [CalendarPreviewLayout.Placed]
        let events: [CalendarPreviewLayout.Placed]
        let tasks: [BlockOnDay]
    }

    let day: CalendarDate
    let list: List
    let chart: Chart

    init(blocks: [Block], on day: CalendarDate) {
        self.day = day
        let clouds = CalendarPreviewLayout(blocks: blocks.filter { $0.type == .cloud }, on: day)
        let events = CalendarPreviewLayout(blocks: blocks.filter { $0.type == .event }, on: day)
        let tasks = CalendarPreviewLayout(blocks: blocks.filter { $0.type == .task }, on: day)
        let timedTasks = tasks.placed.map(\.entry)

        list = List(
            untimed: events.untimed + tasks.untimed,
            timed: BlockOnDay.sortedStably((clouds.placed + events.placed).map(\.entry) + timedTasks))
        chart = Chart(clouds: clouds.placed, events: events.placed, tasks: timedTasks)
    }
}
