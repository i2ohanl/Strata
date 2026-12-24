//
//  StreakTarget.swift
//  Strata
//

import Foundation

/// How many days a week a streak asks for, with every change kept so earlier days are judged by the target they had.
nonisolated struct StreakTarget: Equatable, Sendable {
    static let daysPerWeek = 7
    static let allowed = 1...daysPerWeek

    struct Entry: Equatable, Sendable, Codable {
        let startDate: CalendarDate
        let daysPerWeek: Int

        enum CodingKeys: String, CodingKey {
            case startDate = "start_date"
            case daysPerWeek = "days_per_week"
        }
    }

    /// Never empty, oldest first, at most one per day.
    private(set) var entries: [Entry]

    init(daysPerWeek: Int, from day: CalendarDate) {
        entries = [Entry(startDate: day, daysPerWeek: Self.clamped(daysPerWeek))]
    }

    /// Days before the first entry, such as ones filled in later, are judged by it too.
    func value(on day: CalendarDate) -> Int {
        (entries.last { $0.startDate <= day } ?? entries[0]).daysPerWeek
    }

    /// How many days may go unmarked in the 7 days that begin on `day`.
    func restDaysAllowed(from day: CalendarDate) -> Int {
        Self.daysPerWeek - value(on: day)
    }

    /// Replaces a change already made that day.
    mutating func change(to daysPerWeek: Int, from day: CalendarDate) {
        let daysPerWeek = Self.clamped(daysPerWeek)
        let earlier = entries.filter { $0.startDate < day }
        guard earlier.last?.daysPerWeek != daysPerWeek else {
            entries = earlier
            return
        }
        entries = earlier + [Entry(startDate: day, daysPerWeek: daysPerWeek)]
    }

    private static func clamped(_ daysPerWeek: Int) -> Int {
        min(max(daysPerWeek, allowed.lowerBound), allowed.upperBound)
    }
}

/// Stored as the bare list of entries.
nonisolated extension StreakTarget: Codable {
    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let entries = try container.decode([Entry].self)

        guard !entries.isEmpty,
              entries.allSatisfy({ Self.allowed.contains($0.daysPerWeek) }),
              Set(entries.map(\.startDate)).count == entries.count
        else {
            throw DecodingError.dataCorruptedError(
                in: container, debugDescription: "Not a list of streak targets, one per day, each 1 to 7")
        }
        self.entries = entries.sorted { $0.startDate < $1.startDate }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(entries)
    }
}
