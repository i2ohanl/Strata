//
//  ClockTime+Typed.swift
//  Strata
//

import Foundation

nonisolated extension ClockTime {
    init?(typed text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, trimmed.allSatisfy({ $0.isASCII && ($0.isNumber || $0 == ":") }) else {
            return nil
        }

        if let colon = trimmed.firstIndex(of: ":") {
            let hour = trimmed[..<colon]
            let minute = trimmed[trimmed.index(after: colon)...]
            guard (1...2).contains(hour.count), minute.count == 2,
                  let hour = Int(hour), let minute = Int(minute) else { return nil }
            self.init(hour: hour, minute: minute)
            return
        }

        switch trimmed.count {
        case 1, 2:
            self.init(hour: Int(trimmed)!, minute: 0)
        case 3:
            self.init(hour: Int(trimmed.prefix(1))!, minute: Int(trimmed.suffix(2))!)
        case 4:
            self.init(hour: Int(trimmed.prefix(2))!, minute: Int(trimmed.suffix(2))!)
        default:
            return nil
        }
    }
}
