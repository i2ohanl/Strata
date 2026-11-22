//
//  MonthViewStyle.swift
//  Strata
//

enum MonthViewStyle {
    case pills
    case fill

    mutating func toggle() {
        self = self == .pills ? .fill : .pills
    }
}
