//
//  CalendarDate+Formatting.swift
//  Strata
//

import Foundation

nonisolated extension CalendarDate {
    func formatted(_ template: String) -> String {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: startOfDay())
    }
}
