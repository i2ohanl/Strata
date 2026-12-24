//
//  ReelRows.swift
//  Strata
//

import CoreGraphics

/// A reel's items repeated over enough rows that scrolling never reaches an end.
nonisolated struct ReelRows: Equatable, Sendable {
    let itemCount: Int
    let rowHeight: CGFloat
    let visibleHeight: CGFloat

    private static let turns = 101

    var count: Int { itemCount * Self.turns }

    func item(at row: Int) -> Int { row % itemCount }

    /// The item's row in the middle turn, with as much reel above as below.
    func startRow(for item: Int) -> Int { Self.turns / 2 * itemCount + item }

    func offset(centering row: Int) -> CGFloat {
        (CGFloat(row) + 0.5) * rowHeight - visibleHeight / 2
    }

    func centeredRow(at offset: CGFloat) -> Int {
        let row = Int(((offset + visibleHeight / 2) / rowHeight).rounded(.down))
        return min(max(row, 0), count - 1)
    }
}
