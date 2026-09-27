//
//  CalendarDate.swift
//  Strata
//

import Foundation

/// A date on the calendar with no time and no zone: "the 14th of September 2026".
///
/// Deliberately *not* Foundation's `Date`, which is an instant on the timeline.
/// §5 keeps date and time as separate keys so that a wall-clock intention is
/// never collapsed into a point in time — this type makes that collapse
/// unrepresentable rather than merely discouraged.
///
/// Encodes as the zero-padded ISO string `"2026-09-14"`. Zero-padding is what
/// makes the string form sort in calendar order.
nonisolated struct CalendarDate: Hashable, Comparable, Sendable, Codable, CustomStringConvertible {
    let year: Int
    let month: Int
    let day: Int

    /// Fails for dates that do not exist, including 31 April and 29 February
    /// in a common year.
    init?(year: Int, month: Int, day: Int) {
        guard year >= 1, (1...12).contains(month) else { return nil }
        guard (1...Self.daysIn(month: month, year: year)).contains(day) else { return nil }

        self.year = year
        self.month = month
        self.day = day
    }

    /// Parses the storage form. Strict: exactly `YYYY-MM-DD`, ASCII digits,
    /// zero-padded. `"2026-9-1"` is rejected — accepting it would mean writing
    /// back a string that no longer sorts correctly.
    init?(_ string: String) {
        let parts = string.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3,
              parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              parts.allSatisfy(Self.isASCIIDigits),
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2])
        else { return nil }

        self.init(year: year, month: month, day: day)
    }

    var description: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)

        guard let date = CalendarDate(string) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Not a valid YYYY-MM-DD date: \"\(string)\"")
        }
        self = date
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }

    // MARK: - Days on the calendar

    // Arithmetic runs on a Gregorian calendar whatever the device's own is
    // set to: `year`, `month` and `day` are ISO fields (§5), and a Buddhist
    // or Hebrew calendar would hand back different numbers for them.

    /// The date `date` falls on in `timeZone` — "what day is it" for this
    /// device.
    init(_ date: Date, in timeZone: TimeZone = .current) {
        let parts = Self.gregorian(timeZone).dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year!, month: parts.month!, day: parts.day!)!
    }

    /// Midnight at the start of this date in `timeZone`. For formatting and
    /// day arithmetic — never stored.
    func startOfDay(in timeZone: TimeZone = .current) -> Date {
        Self.gregorian(timeZone).date(from: DateComponents(year: year, month: month, day: day))!
    }

    /// The date `days` later (earlier, when negative).
    func adding(days: Int) -> CalendarDate {
        let moved = Self.gregorian(.gmt).date(byAdding: .day, value: days, to: startOfDay(in: .gmt))!
        return CalendarDate(moved, in: .gmt)
    }

    /// Whole days from `other` to this date: positive when this is later.
    func days(since other: CalendarDate) -> Int {
        Self.gregorian(.gmt).dateComponents(
            [.day], from: other.startOfDay(in: .gmt), to: startOfDay(in: .gmt)).day!
    }

    private static func gregorian(_ timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    private static func isASCIIDigits(_ text: Substring) -> Bool {
        !text.isEmpty && text.allSatisfy { $0.isASCII && $0.isNumber }
    }

    private static func daysIn(month: Int, year: Int) -> Int {
        switch month {
        case 1, 3, 5, 7, 8, 10, 12: 31
        case 4, 6, 9, 11: 30
        case 2: isLeapYear(year) ? 29 : 28
        default: 0
        }
    }

    private static func isLeapYear(_ year: Int) -> Bool {
        (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
    }
}
