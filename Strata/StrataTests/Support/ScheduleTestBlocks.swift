//
//  ScheduleTestBlocks.swift
//  StrataTests
//

import Foundation
@testable import Strata

private let zone = TimeZoneID("Australia/Melbourne")!

func eventBlock(_ title: String, _ start: String, _ startTime: String,
                _ end: String, _ endTime: String) -> Block {
    Block(ownerID: UUID(), payload: .event(
        .placed(startDate: CalendarDate(start)!, startTime: ClockTime(startTime)!,
                endDate: CalendarDate(end)!, endTime: ClockTime(endTime)!, timezone: zone),
        EventContent(title: title)), updatedAt: Date())
}

func untimedEventBlock(_ title: String, _ day: String, minutes: Int = 30) -> Block {
    Block(ownerID: UUID(), payload: .event(
        .unplaced(startDate: CalendarDate(day)!, durationMinutes: minutes), EventContent(title: title)),
          updatedAt: Date())
}

func taskBlock(_ title: String, _ day: String, _ at: String? = nil) -> Block {
    let taskTime: TaskTime = if let at {
        .placed(date: CalendarDate(day)!, time: ClockTime(at)!, timezone: zone)
    } else {
        .unplaced(date: CalendarDate(day)!)
    }
    return Block(ownerID: UUID(), payload: .task(taskTime, TaskContent(title: title)), updatedAt: Date())
}

func cloudBlock(_ title: String, _ day: String, _ start: String, _ end: String) -> Block {
    Block(ownerID: UUID(), payload: .cloud(
        CloudTime(startDate: CalendarDate(day)!, startTime: ClockTime(start)!,
                  endDate: CalendarDate(day)!, endTime: ClockTime(end)!, timezone: zone),
        CloudContent(title: title)), updatedAt: Date())
}

func titles(of entries: [PerDayTimelineEntry]) -> [String] {
    entries.map { entry in
        switch entry.block.payload {
        case let .event(_, content): content.title
        case let .task(_, content): content.title
        case let .cloud(_, content): content.title
        default: "?"
        }
    }
}
