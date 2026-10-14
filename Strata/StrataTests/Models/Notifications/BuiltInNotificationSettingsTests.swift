//
//  BuiltInNotificationSettingsTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct BuiltInNotificationSettingsTests {
    private let settings = BuiltInNotificationSettings()
    private let date = CalendarDate("2026-09-28")!
    private let zone = TimeZoneID("Australia/Melbourne")!

    private func block(_ kind: BlockKind) -> Block {
        Block(ownerID: UUID(), kind: kind, updatedAt: Date())
    }

    @Test func eventsAndTasksAreRemindedThirtyMinutesBeforeOrAtEightAm() {
        let event = block(.event(.unplaced(startDate: date, durationMinutes: 30), EventContent(title: "E")))
        let task = block(.task(.unplaced(date: date), TaskContent(title: "T")))

        for block in [event, task] {
            let rule = settings.rule(for: block)
            #expect(rule.isEnabled)
            #expect(rule.leadMinutes == 30)
            #expect(rule.untimedAt == ClockTime(hour: 8, minute: 0))
        }
    }

    @Test func cloudsAndContentBlocksAreNotReminded() {
        let cloudTime = CloudTime(startDate: date, startTime: ClockTime(hour: 9, minute: 0)!,
                                  endDate: date, endTime: ClockTime(hour: 10, minute: 0)!, timezone: zone)
        let blocks = [
            block(.cloud(cloudTime, CloudContent(title: "C"))),
            block(.note(NoteContent(title: "N"))),
            block(.todo(TodoContent(text: "T"))),
            block(.text(TextContent(text: "T"))),
            block(.header2(Header2Content(text: "H"))),
            block(.project(ProjectContent(title: "P"))),
        ]
        for block in blocks {
            #expect(!settings.rule(for: block).isEnabled)
        }
    }
}
