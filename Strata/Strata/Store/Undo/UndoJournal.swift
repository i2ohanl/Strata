//
//  UndoJournal.swift
//  Strata
//

import Foundation
import Observation

/// Memory only and capped, oldest dropped first. A new edit ends the redo history.
@Observable
final class UndoJournal {
    static let defaultLimit = 100

    private let limit: Int
    private var undoable: [UndoEntry] = []
    private var redoable: [UndoEntry] = []

    init(limit: Int = UndoJournal.defaultLimit) {
        self.limit = limit
    }

    var canUndo: Bool { !undoable.isEmpty }
    var canRedo: Bool { !redoable.isEmpty }

    /// Reading either doesn't move it; `didUndo` and `didRedo` do, once the database has actually changed.
    var nextUndo: UndoEntry? { undoable.last }
    var nextRedo: UndoEntry? { redoable.last }

    func record(_ entry: UndoEntry) {
        undoable.append(entry)
        if undoable.count > limit {
            undoable.removeFirst(undoable.count - limit)
        }
        redoable.removeAll()
    }

    func didUndo() {
        guard let entry = undoable.popLast() else { return }
        redoable.append(entry)
    }

    func didRedo() {
        guard let entry = redoable.popLast() else { return }
        undoable.append(entry)
    }

    func clear() {
        undoable.removeAll()
        redoable.removeAll()
    }
}
