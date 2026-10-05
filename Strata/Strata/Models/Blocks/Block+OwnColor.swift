//
//  Block+OwnColor.swift
//  Strata
//

extension Block {
    /// The colour this block was given itself, as stored — `nil` when it
    /// follows its project's (§4), and for types that have none.
    nonisolated var ownColor: String? {
        switch kind {
        case let .event(_, content): content.color
        case let .task(_, content): content.color
        case let .cloud(_, content): content.color
        case .note, .todo, .text, .header2, .project: nil
        }
    }
}
