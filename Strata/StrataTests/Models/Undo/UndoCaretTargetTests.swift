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

    @Test func lastRestoredBlockWithWords() {
        let a = text("A"), b = text("B"), c = text("C")

        #expect(UndoCaretTarget.target(restoredIDs: [a.id, c.id], pageBefore: [a, b, c], pageAfter: [a, b, c])?.id == c.id)
        #expect(UndoCaretTarget.target(restoredIDs: [a.id], pageBefore: [b], pageAfter: [a, b])?.id == a.id)
    }

    @Test func blockPutBackWholeGetsTheEnd() {
        let a = text("A"), b = text("B")

        #expect(UndoCaretTarget.target(restoredIDs: [a.id], pageBefore: [b], pageAfter: [a, b])
                == UndoCaretTarget.Target(id: a.id, offset: nil))
    }

    @Test func restoredNotesAreSkipped() {
        let a = text("A"), n = note(), b = text("B")

        #expect(UndoCaretTarget.target(restoredIDs: [a.id, n.id], pageBefore: [b], pageAfter: [a, n, b])?.id == a.id)
        #expect(UndoCaretTarget.target(restoredIDs: [n.id], pageBefore: [a], pageAfter: [a, n]) == nil)
    }

    @Test func vanishedBlockFallsBackToTheOneAbove() {
        let a = text("A"), n = note(), added = text("New"), b = text("B")

        #expect(UndoCaretTarget.target(restoredIDs: [], pageBefore: [a, added, b], pageAfter: [a, b])?.id == a.id)
        #expect(UndoCaretTarget.target(restoredIDs: [], pageBefore: [a, n, added], pageAfter: [a, n])?.id == a.id)
        #expect(UndoCaretTarget.target(restoredIDs: [], pageBefore: [a, added, b], pageAfter: [a, b])?.offset == nil)
    }

    @Test func noTargetWhenNothingChangedOrNothingIsAbove() {
        let a = text("A"), added = text("New")

        #expect(UndoCaretTarget.target(restoredIDs: [], pageBefore: [a], pageAfter: [a]) == nil)
        #expect(UndoCaretTarget.target(restoredIDs: [], pageBefore: [added], pageAfter: []) == nil)
    }

    // MARK: - Typing: the caret goes to the end of what changed

    @Test func undoneTypingAtTheEnd() {
        let typed = text("alpha beta")
        let undone = reworded(typed, "alpha")

        #expect(UndoCaretTarget.target(restoredIDs: [typed.id], pageBefore: [typed], pageAfter: [undone])?.offset == 5)
    }

    @Test func typingInTheMiddle() {
        let withX = text("abXcd")
        let without = reworded(withX, "abcd")

        #expect(UndoCaretTarget.target(restoredIDs: [withX.id], pageBefore: [withX], pageAfter: [without])?.offset == 2)
        #expect(UndoCaretTarget.target(restoredIDs: [withX.id], pageBefore: [without], pageAfter: [withX])?.offset == 3)
    }

    @Test func typingAtTheStart() {
        let withTail = text("one two")
        let without = reworded(withTail, "two")

        #expect(UndoCaretTarget.target(restoredIDs: [withTail.id], pageBefore: [withTail], pageAfter: [without])?.offset == 0)
    }

    @Test func overlappingSharedEnds() {
        let long = text("aaa")
        let short = reworded(long, "aa")

        #expect(UndoCaretTarget.target(restoredIDs: [long.id], pageBefore: [long], pageAfter: [short])?.offset == 2)
        #expect(UndoCaretTarget.target(restoredIDs: [long.id], pageBefore: [short], pageAfter: [long])?.offset == 3)
    }

    @Test func unchangedWordsGetTheEnd() {
        let a = text("same")

        #expect(UndoCaretTarget.target(restoredIDs: [a.id], pageBefore: [a], pageAfter: [a])?.offset == nil)
    }
}
