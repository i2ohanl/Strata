//
//  Block+OwnColor.swift
//  Strata
//

extension Block {
    nonisolated var ownColor: String? {
        switch payload {
        case let .event(_, content): content.color
        case let .task(_, content): content.color
        case let .cloud(_, content): content.color
        default: nil
        }
    }
}
