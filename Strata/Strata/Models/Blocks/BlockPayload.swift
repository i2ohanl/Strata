//
//  BlockPayload.swift
//  Strata
//

import Foundation

/// What distinguishes one type of block from another: the `time` and
/// `content` blobs, as a case per type. Calendar blocks carry both.
nonisolated enum BlockPayload: Hashable, Sendable {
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
