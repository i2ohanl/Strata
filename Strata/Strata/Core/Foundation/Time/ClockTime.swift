//
//  ClockTime.swift
//  Strata
//

import Foundation

nonisolated struct ClockTime: Hashable, Comparable, Sendable, Codable, CustomStringConvertible {
    static let minutesPerHour = 60
    static let hoursPerDay = 24
    static let minutesPerDay = hoursPerDay * minutesPerHour

    let hour: Int
    let minute: Int

    init?(hour: Int, minute: Int) {
        guard (0...23).contains(hour), (0...59).contains(minute) else { return nil }

        self.hour = hour
        self.minute = minute
    }

    init?(_ string: String) {
        let parts = string.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2,
              parts[0].count == 2, parts[1].count == 2,
              parts.allSatisfy(Self.isASCIIDigits),
              let hour = Int(parts[0]), let minute = Int(parts[1])
        else { return nil }

        self.init(hour: hour, minute: minute)
    }

    var description: String {
        String(format: "%02d:%02d", hour, minute)
    }

    init(_ date: Date, in timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        self.init(hour: parts.hour!, minute: parts.minute!)!
    }

    var minutesSinceMidnight: Int {
        hour * Self.minutesPerHour + minute
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.hour, lhs.minute) < (rhs.hour, rhs.minute)
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)

        guard let time = ClockTime(string) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Not a valid HH:MM time: \"\(string)\"")
        }
        self = time
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }

    private static func isASCIIDigits(_ text: Substring) -> Bool {
        !text.isEmpty && text.allSatisfy { $0.isASCII && $0.isNumber }
    }
}
