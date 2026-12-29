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
            .project, .color, .location, .notes, .cancel, .create, .tabs])
    }

    @Test func anUntimedEventStopsAtItsDayAndLength() {
        var draft = draft(.event)
        draft.isTimed = false
        #expect(ItemDialogFocus.stops(for: draft).prefix(4) == [.title, .timed, .startDate, .length])
    }

    @Test func aTaskHasNoSwitchOrLocationAndACloudHasNoSwitch() {
        #expect(ItemDialogFocus.stops(for: draft(.task)) == [
            .title, .startDate, .startTime, .project, .color, .notes, .cancel, .create, .tabs])
        #expect(!ItemDialogFocus.stops(for: draft(.cloud)).contains(.timed))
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
}
