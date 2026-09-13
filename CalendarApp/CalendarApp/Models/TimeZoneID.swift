//
//  TimeZoneID.swift
//  CalendarApp
//

import Foundation

/// An IANA timezone name, e.g. `"Australia/Melbourne"`.
///
/// Stored on every placed block's `time` blob in v1 and read in v2 (§3), which
/// is why it is carried now even though nothing consumes it yet.
///
/// Validation is deliberately asymmetric. Creating one requires an identifier
/// the system recognises, so a typo cannot be written. Decoding accepts any
/// non-empty string, because the IANA database changes and zones do get
/// renamed or retired — a strict decode would make previously valid rows
/// unreadable. Use `timeZone` to resolve, and handle `nil`.
nonisolated struct TimeZoneID: Hashable, Sendable, Codable, CustomStringConvertible {
    let identifier: String

    /// Fails when the system does not recognise the identifier.
    init?(_ identifier: String) {
        guard TimeZone(identifier: identifier) != nil else { return nil }
        self.identifier = identifier
    }

    /// The zone this device is currently in. Seeded into `home_zone` and
    /// copied onto placed blocks at creation (§5).
    static var current: TimeZoneID {
        TimeZoneID(unchecked: TimeZone.current.identifier)
    }

    private init(unchecked identifier: String) {
        self.identifier = identifier
    }

    /// `nil` when the identifier is not in this system's timezone database.
    var timeZone: TimeZone? {
        TimeZone(identifier: identifier)
    }

    var description: String { identifier }

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let identifier = try container.decode(String.self)

        guard !identifier.isEmpty else {
            throw DecodingError.dataCorruptedError(
                in: container, debugDescription: "Timezone identifier is empty")
        }
        self.identifier = identifier
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(identifier)
    }
}
