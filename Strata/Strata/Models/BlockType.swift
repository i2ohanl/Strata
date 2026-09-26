//
//  BlockType.swift
//  Strata
//

import Foundation

/// The code-side type registry §5 calls for.
///
/// The `type` column is free text with no DB `CHECK`, deliberately: adding a
/// ninth type stays a code change and never a table rebuild. This enum is the
/// validation that replaces the constraint — `BlockType(rawValue:)` returning
/// `nil` is how an unknown type is caught on the way in.
nonisolated enum BlockType: String, CaseIterable, Sendable, Codable {
    case event
    case task
    case cloud
    case note
    case todo
    case text
    case header2 = "header_2"
    case project

    /// Calendar types carry a `time` blob; content types store NULL (§5).
    /// `project` is a container and has no time of its own.
    var hasTime: Bool {
        switch self {
        case .event, .task, .cloud: true
        case .note, .todo, .text, .header2, .project: false
        }
    }

    /// §4: a note may contain only content blocks — `text`, `header_2`, `todo`,
    /// and other notes. It can never hold a calendar block.
    var isContentBlock: Bool {
        switch self {
        case .note, .todo, .text, .header2: true
        case .event, .task, .cloud, .project: false
        }
    }
}
