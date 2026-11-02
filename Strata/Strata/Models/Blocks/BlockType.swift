//
//  BlockType.swift
//  Strata
//

import Foundation

/// The `type` column's values. The column is free text, so `BlockType(rawValue:)`
/// returning `nil` is how an unknown type is caught.
nonisolated enum BlockType: String, CaseIterable, Sendable, Codable {
    case event
    case task
    case cloud
    case note
    case todo
    case text
    case header2 = "header_2"
    case project

    var isCalendarBlock: Bool {
        switch self {
        case .event, .task, .cloud: true
        case .note, .todo, .text, .header2, .project: false
        }
    }

    var isContentBlock: Bool {
        switch self {
        case .note, .todo, .text, .header2: true
        case .event, .task, .cloud, .project: false
        }
    }
}
