//
//  BlockKind.swift
//  Strata
//

import Foundation

/// The eight-type union (§2 — enums with associated values). Each case carries
/// exactly the blobs its type has: calendar types a time and a content,
/// content types and `project` a content alone.
nonisolated enum BlockKind: Hashable, Sendable {
    case event(EventTime, EventContent)
    case task(TaskTime, TaskContent)
    case cloud(CloudTime, CloudContent)
    case note(NoteContent)
    case todo(TodoContent)
    case text(TextContent)
    case header2(Header2Content)
    case project(ProjectContent)

    var type: BlockType {
        switch self {
        case .event: .event
        case .task: .task
        case .cloud: .cloud
        case .note: .note
        case .todo: .todo
        case .text: .text
        case .header2: .header2
        case .project: .project
        }
    }
}
