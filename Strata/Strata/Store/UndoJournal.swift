//
//  UndoJournal.swift
//  Strata
//

import Foundation
import Observation

/// The history of edits that can be undone, newest last: a stack to undo
/// from and a stack to redo from.
///
/// Memory only — it is gone when the app quits — and capped, the oldest
/// entry dropping out first. It holds the entries and nothing more; making
/// the database match an entry is `BlockStore`'s.
///
/// A new edit ends the redo history, as in any editor: what was undone can
/// no longer be brought back once something else has been done.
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

    /// The edit an undo would reverse, and the one a redo would repeat.
    /// Reading either doesn't move it; `didUndo` and `didRedo` do, once the
    /// database has actually changed.
    var nextUndo: UndoEntry? { undoable.last }
    var nextRedo: UndoEntry? { redoable.last }

    /// Notes a fresh edit. Anything that had been undone is forgotten.
    func record(_ entry: UndoEntry) {
        undoable.append(entry)
        if undoable.count > limit {
            undoable.removeFirst(undoable.count - limit)
        }
        redoable.removeAll()
    }

    /// The newest undoable edit has been reversed; it can now be redone.
    func didUndo() {
        guard let entry = undoable.popLast() else { return }
        redoable.append(entry)
    }

    /// The newest redoable edit has been repeated; it can be undone again.
    func didRedo() {
        guard let entry = redoable.popLast() else { return }
        undoable.append(entry)
    }

    /// Forgets everything. Used when what the entries refer to is no longer
    /// what's on screen.
    func clear() {
        undoable.removeAll()
        redoable.removeAll()
    }
}
