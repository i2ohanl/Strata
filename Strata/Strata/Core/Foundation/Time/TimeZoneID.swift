//
//  TimeZoneID.swift
//  Strata
//

import Foundation

/// Creating one requires a recognised identifier; decoding accepts any non-empty string,
/// so a zone retired from the IANA database does not make old rows unreadable.
nonisolated struct TimeZoneID: Hashable, Sendable, Codable, CustomStringConvertible {
    let identifier: String

    init?(_ identifier: String) {
        guard TimeZone(identifier: identifier) != nil else { return nil }
        self.identifier = identifier
    }

    static var current: TimeZoneID {
        TimeZoneID(unchecked: TimeZone.current.identifier)
    }

    private init(unchecked identifier: String) {
        self.identifier = identifier
    }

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
