//
//  AreaChoice.swift
//  Strata
//

import Foundation

/// What an Area menu picked: an area there is, or the name of one to create.
nonisolated enum AreaChoice: Equatable, Sendable {
    case existing(UUID)
    case new(String)
}
