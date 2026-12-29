//
//  ItemDialogFocusTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct ItemDialogFocusTests {
    private func draft(_ type: CalendarItemDraft.ItemType) -> CalendarItemDraft {
        var draft = CalendarItemDraft(type: type, projectID: UUID(), on: CalendarDate("2026-12-28")!)
        draft.title = "Talk"
        return draft
    }

    @Test func aTimedEventStopsAtBothDatesAndTimes() {
        #expect(ItemDialogFocus.stops(for: draft(.event)) == [
            .title, .timed, .startDate, .startTime, .endDate, .endTime,
            .project, .color, .location, .notes, .cancel, .confirm, .tabs])
    }

    @Test func anUntimedEventStopsAtItsDayAndLength() {
        var draft = draft(.event)
        draft.isTimed = false
        #expect(ItemDialogFocus.stops(for: draft).prefix(4) == [.title, .timed, .startDate, .length])
    }

    @Test func aTaskHasNoSwitchOrLocationAndACloudHasNoSwitch() {
        #expect(ItemDialogFocus.stops(for: draft(.task)) == [
            .title, .startDate, .startTime, .project, .color, .notes, .cancel, .confirm, .tabs])
        #expect(!ItemDialogFocus.stops(for: draft(.cloud)).contains(.timed))
    }

    @Test func editingSkipsTheFixedTypeAndProjectAndEndsOnDelete() {
        #expect(ItemDialogFocus.stops(for: draft(.event), isEditing: true) == [
            .title, .timed, .startDate, .startTime, .endDate, .endTime,
            .color, .location, .notes, .cancel, .confirm, .delete])
        #expect(ItemDialogFocus.stops(for: draft(.task), isEditing: true) == [
            .title, .startDate, .startTime, .color, .notes, .cancel, .confirm, .delete])
    }

    @Test func theDeleteQuestionStartsOnDeletingAndKeepsTabToItsTwoButtons() {
        let stops = ItemDialogFocus.deletionStops
        #expect(stops.first == .confirmDelete)
        #expect(ItemDialogFocus.confirmDelete.next(in: stops) == .keep)
        #expect(ItemDialogFocus.keep.next(in: stops) == .confirmDelete)
    }

    @Test func theFirstProblemIsTheFieldToFix() {
        var draft = draft(.event)
        #expect(ItemDialogFocus.firstProblem(in: draft) == nil)
        draft.endTime = draft.startTime
        #expect(ItemDialogFocus.firstProblem(in: draft) == .endTime)
        draft.title = " "
        #expect(ItemDialogFocus.firstProblem(in: draft) == .title)
    }

    @Test func aBadLengthIsAProblemOnlyWhileUntimed() {
        var draft = draft(.event)
        draft.durationText = "soon"
        #expect(ItemDialogFocus.firstProblem(in: draft) == nil)
        draft.isTimed = false
        #expect(ItemDialogFocus.firstProblem(in: draft) == .length)
    }

    @Test func anEventWithoutTimesIsFixedAtItsStartTime() {
        var draft = CalendarItemDraft(type: .event, projectID: UUID())
        draft.clearStartTime()
        draft.endTime = nil
        draft.title = "Talk"
        #expect(ItemDialogFocus.firstProblem(in: draft) == .startTime)
    }

    @Test func anOverlappedCloudIsFixedAtTheStartTimeOnceTheRestIsRight() {
        let other = Block(ownerID: UUID(), payload: .text(TextContent(text: "")), updatedAt: Date())
        var draft = draft(.cloud)
        #expect(ItemDialogFocus.firstProblem(in: draft, clashingWith: other) == .startTime)
        draft.title = ""
        #expect(ItemDialogFocus.firstProblem(in: draft, clashingWith: other) == .title)
    }
}
