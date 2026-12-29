//
//  CalendarItemDraft+Labels.swift
//  Strata
//

import Foundation

nonisolated extension CalendarItemDraft {
    var untitledName: String { "New \(type.name)" }

    /// "Mon 28 – Wed 30 Dec, 2d" for an item of a day or more.
    var daysLabel: String? {
        guard isPlacedSpan, let spanMinutes, spanMinutes >= ClockTime.minutesPerDay, let spanLabel else { return nil }
        let isOneMonth = startDate.formatted("MMMy") == endDate.formatted("MMMy")
        return "\(startDate.formatted(isOneMonth ? "EEEd" : "EEEdMMM")) – \(endDate.formatted("EEEdMMM")), \(spanLabel)"
    }

    static func overlapMessage(with cloud: Block) -> String {
        BlockStoreError.cloudOverlaps(cloud.id, title: cloud.calendarTitle).localizedDescription
    }

    /// A refusal, such as overlapping clouds, reads as a plain statement, not a failure.
    func failureMessage(_ error: Error, verb: String) -> String {
        (error as? BlockStoreError)?.errorDescription
            ?? "Couldn't \(verb) \(type.name): \(error.localizedDescription)"
    }
}
