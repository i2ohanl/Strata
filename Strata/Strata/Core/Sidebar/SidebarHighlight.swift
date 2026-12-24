//
//  SidebarHighlight.swift
//  Strata
//

import Foundation

/// Where the keyboard is in the sidebar, apart from the open project: moving it opens nothing.
nonisolated struct SidebarHighlight: Equatable {
    enum Direction { case next, previous }

    private(set) var rowID: UUID?
    /// Off after a click, so the border only follows the keyboard.
    private var isShown = false

    /// The row with the border, the only one keys act on.
    var shownRowID: UUID? { isShown ? rowID : nil }

    mutating func noteClick(on id: UUID?) {
        isShown = false
        if let id { rowID = id }
    }

    /// Back on the row it was last on, or on `startID` with none.
    mutating func enter(at startID: UUID?) {
        isShown = true
        rowID = rowID ?? startID
    }

    /// False when there is no row that way. With no row yet, it goes to `startID`.
    mutating func move(_ direction: Direction, in rows: SidebarRows, startingAt startID: UUID?) -> Bool {
        isShown = true
        guard let rowID else {
            rowID = startID
            return true
        }
        let neighbour = direction == .next ? rows.rowID(after: rowID) : rows.rowID(before: rowID)
        guard let neighbour else { return false }
        self.rowID = neighbour
        return true
    }

    /// So coming back round doesn't land on the end just left.
    mutating func forgetRow() {
        rowID = nil
    }

    mutating func wrapRound(_ direction: Direction, in rows: SidebarRows) {
        rowID = direction == .next ? rows.firstRowID : rows.lastRowID
    }

    /// When rows are hidden or removed, falls back to the nearest area still shown.
    mutating func follow(_ rows: SidebarRows) {
        rowID = rowID.flatMap(rows.nearestShownRowID)
    }
}
