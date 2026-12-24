//
//  UndoJournalTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

@MainActor
struct UndoJournalTests {
    private func entry() -> UndoEntry {
        UndoEntry(rows: [], childrenChanges: [UndoEntry.ChildrenChange(id: UUID(), before: nil, after: nil)])
    }

    @Test func startsEmpty() {
        let journal = UndoJournal()

        #expect(!journal.canUndo)
        #expect(!journal.canRedo)
        #expect(journal.nextUndo == nil)
        #expect(journal.nextRedo == nil)
    }

    @Test func undoAndRedoWalkTheEditsNewestFirst() {
        let journal = UndoJournal()
        let first = entry(), second = entry()
        journal.record(first)
        journal.record(second)

        #expect(journal.nextUndo == second)
        journal.didUndo()
        #expect(journal.nextUndo == first)
        #expect(journal.nextRedo == second)

        journal.didRedo()
        #expect(journal.nextUndo == second)
        #expect(!journal.canRedo)
    }

    @Test func aNewEditEndsTheRedoHistory() {
        let journal = UndoJournal()
        journal.record(entry())
        journal.didUndo()
        #expect(journal.canRedo)

        journal.record(entry())

        #expect(!journal.canRedo)
    }

    @Test func dropsTheOldestEditsPastTheLimit() {
        let journal = UndoJournal(limit: 3)
        let entries = (0..<5).map { _ in entry() }
        entries.forEach(journal.record)

        var undone: [UndoEntry] = []
        while let next = journal.nextUndo {
            undone.append(next)
            journal.didUndo()
        }

        #expect(undone == Array(entries.suffix(3).reversed()))
    }

    @Test func defaultLimitIsOneHundred() {
        let journal = UndoJournal()
        (0..<150).forEach { _ in journal.record(entry()) }

        var count = 0
        while journal.canUndo {
            journal.didUndo()
            count += 1
        }

        #expect(count == 100)
    }

    @Test func clearForgetsBothSides() {
        let journal = UndoJournal()
        journal.record(entry())
        journal.record(entry())
        journal.didUndo()

        journal.clear()

        #expect(!journal.canUndo)
        #expect(!journal.canRedo)
    }
}
