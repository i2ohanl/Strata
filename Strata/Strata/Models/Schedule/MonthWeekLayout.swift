//
//  MonthWeekLayout.swift
//  Strata
//

import Foundation

/// Gives a block spanning several days of one week the same row on each of them, so it can be drawn as one bar.
nonisolated struct MonthWeekLayout: Equatable {
    struct Slot: Equatable {
        let entry: BlockOnDay
        let continuesFromPrevious: Bool
        let continuesToNext: Bool
    }

    /// Per day of the week, per row; `nil` is a gap left by a bar that spans other days.
    private(set) var rowsByDay: [[Slot?]]

    init(entriesByDay: [[BlockOnDay]]) {
        let daysByBlock = Dictionary(grouping: entriesByDay.indices.flatMap { day in
            entriesByDay[day].map { (id: $0.id, day: day) }
        }, by: \.id).mapValues { $0.map(\.day) }

        var rows = Array(repeating: [Slot?](), count: entriesByDay.count)
        var placed = Set<UUID>()

        func place(_ entry: BlockOnDay, days: [Int]) {
            var row = 0
            while days.contains(where: { row < rows[$0].count && rows[$0][row] != nil }) { row += 1 }
            for day in days {
                while rows[day].count <= row { rows[day].append(nil) }
                let shown = entriesByDay[day].first { $0.id == entry.id }!
                rows[day][row] = Slot(
                    entry: shown,
                    continuesFromPrevious: days.contains(day - 1),
                    continuesToNext: days.contains(day + 1))
            }
            placed.insert(entry.id)
        }

        for spanning in [true, false] {
            for day in entriesByDay.indices {
                for entry in entriesByDay[day] where !placed.contains(entry.id) {
                    let days = daysByBlock[entry.id] ?? [day]
                    if (days.count > 1) == spanning { place(entry, days: days) }
                }
            }
        }
        rowsByDay = rows
    }
}
