//
//  UndoCaretTargetTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct UndoCaretTargetTests {
    private let owner = UUID()

    private func text(_ words: String) -> Block {
        Block(ownerID: owner, kind: .text(TextContent(text: words)), updatedAt: Date())
    }

    private func note() -> Block {
        Block(ownerID: owner, kind: .note(NoteContent(title: "Note")), updatedAt: Date())
    }

    /// An edit reversed in the middle of the page puts the caret in the last
    /// of the blocks it put back.
    @Test func lastRestoredBlockWithWords() {
        let a = text("A"), b = text("B"), c = text("C")

        #expect(UndoCaretTarget.choose(restored: [a.id, c.id], before: [a, b, c], after: [a, b, c]) == c.id)
        #expect(UndoCaretTarget.choose(restored: [a.id], before: [b], after: [a, b]) == a.id)
    }

    /// A restored note has no words to put a caret in.
    @Test func restoredNotesAreSkipped() {
        let a = text("A"), n = note(), b = text("B")

        #expect(UndoCaretTarget.choose(restored: [a.id, n.id], before: [b], after: [a, n, b]) == a.id)
        #expect(UndoCaretTarget.choose(restored: [n.id], before: [a], after: [a, n]) == nil)
    }

    /// Undoing an added block puts nothing back; the caret falls to the
    /// worded block above where it was.
    @Test func vanishedBlockFallsBackToTheOneAbove() {
        let a = text("A"), n = note(), added = text("New"), b = text("B")

        #expect(UndoCaretTarget.choose(restored: [], before: [a, added, b], after: [a, b]) == a.id)
        #expect(UndoCaretTarget.choose(restored: [], before: [a, n, added], after: [a, n]) == a.id)
    }

    @Test func noTargetWhenNothingChangedOrNothingIsAbove() {
        let a = text("A"), added = text("New")

        #expect(UndoCaretTarget.choose(restored: [], before: [a], after: [a]) == nil)
        #expect(UndoCaretTarget.choose(restored: [], before: [added], after: []) == nil)
    }
}
