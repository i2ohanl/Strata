//
//  Block+OwnColor.swift
//  Strata
//

extension Block {
    /// The colour stored on the block itself, `nil` when it follows its project's.
    nonisolated var ownColor: String? {
        switch payload {
        case let .event(_, content): content.color
        case let .task(_, content): content.color
        case let .cloud(_, content): content.color
        default: nil
        }
    }
}
