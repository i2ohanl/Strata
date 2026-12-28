//
//  SwatchGrid.swift
//  Strata
//

import Foundation

/// Where an arrow key goes in rows of swatches. It stays put at the edges.
nonisolated struct SwatchGrid {
    enum Move { case left, right, up, down }

    let count: Int
    let columns: Int

    func index(from index: Int, moving move: Move) -> Int {
        let step = switch move {
        case .left: -1
        case .right: 1
        case .up: -columns
        case .down: columns
        }
        let next = index + step
        return (0..<count).contains(next) ? next : index
    }
}
