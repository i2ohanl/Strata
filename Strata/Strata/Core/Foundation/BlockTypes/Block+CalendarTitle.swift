//
//  Block+CalendarTitle.swift
//  Strata
//

import Foundation

nonisolated extension Block {
    var calendarTitle: String {
        switch payload {
        case let .event(_, content): content.title
        case let .task(_, content): content.title
        case let .cloud(_, content): content.title
        default: ""
        }
    }
}
