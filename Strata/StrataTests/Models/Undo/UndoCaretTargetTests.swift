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
        Block(ownerID: owner, payload: .text(TextContent(text: words)), updatedAt: Date())
    }

    private func note() -> Block {
        Block(ownerID: owner, payload: .note(NoteContent(title: "Note")), updatedAt: Date())
    }

    private func reworded(_ block: Block, _ words: String) -> Block {
        var copy = block
        copy.payload = .text(TextContent(text: words))
        return copy
    }

    /// An edit reversed in the middle of the page puts the caret in the last
    /// of the blocks it put back.
    @Test func lastRestoredBlockWithWords() {
        let a = text("A"), b = text("B"), c = text("C")

        #expect(UndoCaretTarget.choose(restored: [a.id, c.id], before: [a, b, c], after: [a, b, c])?.id == c.id)
        #expect(UndoCaretTarget.choose(restored: [a.id], before: [b], after: [a, b])?.id == a.id)
    }

    /// A block put back whole — a deleted one, or one an edit split — has no
    /// earlier words to compare with, so the caret goes to its end.
    @Test func blockPutBackWholeGetsTheEnd() {
        let a = text("A"), b = text("B")

        #expect(UndoCaretTarget.choose(restored: [a.id], before: [b], after: [a, b])
                == UndoCaretTarget.Target(id: a.id, offset: nil))
    }

    /// A restored note has no words to put a caret in.
    @Test func restoredNotesAreSkipped() {
        let a = text("A"), n = note(), b = text("B")

        #expect(UndoCaretTarget.choose(restored: [a.id, n.id], before: [b], after: [a, n, b])?.id == a.id)
        #expect(UndoCaretTarget.choose(restored: [n.id], before: [a], after: [a, n]) == nil)
    }

    /// Undoing an added block puts nothing back; the caret falls to the
    /// worded block above where it was.
    @Test func vanishedBlockFallsBackToTheOneAbove() {
        let a = text("A"), n = note(), added = text("New"), b = text("B")

        #expect(UndoCaretTarget.choose(restored: [], before: [a, added, b], after: [a, b])?.id == a.id)
        #expect(UndoCaretTarget.choose(restored: [], before: [a, n, added], after: [a, n])?.id == a.id)
        #expect(UndoCaretTarget.choose(restored: [], before: [a, added, b], after: [a, b])?.offset == nil)
    }

    @Test func noTargetWhenNothingChangedOrNothingIsAbove() {
        let a = text("A"), added = text("New")

        #expect(UndoCaretTarget.choose(restored: [], before: [a], after: [a]) == nil)
        #expect(UndoCaretTarget.choose(restored: [], before: [added], after: []) == nil)
    }

    // MARK: - Typing: the caret goes to the end of what changed

    /// " beta" typed on the end, undone: the caret is where it was typed.
    @Test func undoneTypingAtTheEnd() {
        let typed = text("alpha beta")
        let undone = reworded(typed, "alpha")

        #expect(UndoCaretTarget.choose(restored: [typed.id], before: [typed], after: [undone])?.offset == 5)
    }

    /// Typing in the middle, undone and redone: the caret sits at the seam,
    /// not at the end of the block.
    @Test func typingInTheMiddle() {
        let withX = text("abXcd")
        let without = reworded(withX, "abcd")

        #expect(UndoCaretTarget.choose(restored: [withX.id], before: [withX], after: [without])?.offset == 2)
        #expect(UndoCaretTarget.choose(restored: [withX.id], before: [without], after: [withX])?.offset == 3)
    }

    /// Words removed from the start: the caret goes to the start.
    @Test func typingAtTheStart() {
        let withTail = text("one two")
        let without = reworded(withTail, "two")

        #expect(UndoCaretTarget.choose(restored: [withTail.id], before: [withTail], after: [without])?.offset == 0)
    }

    /// Repeated letters must not be counted twice: "aaa" to "aa" shares both
    /// of the shorter text's letters from the front, and none are left over
    /// to share from the back.
    @Test func overlappingSharedEnds() {
        let long = text("aaa")
        let short = reworded(long, "aa")

        #expect(UndoCaretTarget.choose(restored: [long.id], before: [long], after: [short])?.offset == 2)
        #expect(UndoCaretTarget.choose(restored: [long.id], before: [short], after: [long])?.offset == 3)
    }

    @Test func unchangedWordsGetTheEnd() {
        let a = text("same")

        #expect(UndoCaretTarget.choose(restored: [a.id], before: [a], after: [a])?.offset == nil)
    }
}
