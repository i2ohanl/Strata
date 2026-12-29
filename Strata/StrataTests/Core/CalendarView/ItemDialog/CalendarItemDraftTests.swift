//
//  CalendarItemDraftTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct CalendarItemDraftTests {
    private let project = UUID()
    private let zone = TimeZoneID("Australia/Melbourne")!
    private let melbourne = TimeZone(identifier: "Australia/Melbourne")!

    private func date(_ string: String) -> CalendarDate { CalendarDate(string)! }
    private func time(_ string: String) -> ClockTime { ClockTime(string)! }

    /// 28 Sep 2026, `clock` in Melbourne.
    private func draft(_ type: CalendarItemDraft.ItemType = .event, at clock: String = "10:12",
                       on day: String? = nil, through lastDay: String? = nil,
                       blankTimes: Bool = false) -> CalendarItemDraft {
        let parts = clock.split(separator: ":").map { Int($0)! }
        let now = Calendar(identifier: .gregorian).date(
            from: DateComponents(timeZone: melbourne, year: 2026, month: 9, day: 28,
                                 hour: parts[0], minute: parts[1]))!
        return CalendarItemDraft(type: type, projectID: project, on: day.map(date), through: lastDay.map(date),
                                 blankTimes: blankTimes, now: now, in: melbourne)
    }

    // MARK: - Defaults

    @Test func startsAtTheNextHalfHourAndLastsAnHour() {
        let draft = draft(at: "10:12")
        #expect(draft.startDate == date("2026-09-28"))
        #expect(draft.startTime == time("10:30"))
        #expect(draft.endDate == date("2026-09-28"))
        #expect(draft.endTime == time("11:30"))
        #expect(draft.spanLabel == "1h")
    }

    @Test func onTheHalfHourTheNextOneIsLater() {
        #expect(draft(at: "10:30").startTime == time("11:00"))
    }

    @Test func lateInTheDayTheStartRollsIntoTomorrow() {
        let draft = draft(at: "23:45")
        #expect(draft.startDate == date("2026-09-29"))
        #expect(draft.startTime == time("00:00"))
        #expect(draft.endTime == time("01:00"))
    }

    @Test func aTaskStartsWithNoTime() {
        let draft = draft(.task)
        #expect(draft.dueTime == nil)
        #expect(draft.startDate == date("2026-09-28"))
    }

    @Test func onTodayTheStartIsStillTheNextHalfHour() {
        let draft = draft(at: "10:12", on: "2026-09-28")
        #expect(draft.startDate == date("2026-09-28"))
        #expect(draft.startTime == time("10:30"))
    }

    @Test func onAnotherDayTheStartIsEightAndLastsAnHour() {
        for day in ["2026-10-06", "2026-09-01"] {
            let draft = draft(at: "10:12", on: day)
            #expect(draft.startDate == date(day))
            #expect(draft.startTime == time("08:00"))
            #expect(draft.endDate == date(day))
            #expect(draft.endTime == time("09:00"))
        }
    }

    @Test func aTaskOnAnotherDayHasThatDateAndNoTime() {
        let draft = draft(.task, on: "2026-10-06")
        #expect(draft.startDate == date("2026-10-06"))
        #expect(draft.dueTime == nil)
    }

    // MARK: - Across several days

    @Test func throughALaterDayEndsAtTheSameTimeOnIt() {
        let draft = draft(at: "10:12", on: "2026-10-06", through: "2026-10-08")
        #expect(draft.startDate == date("2026-10-06"))
        #expect(draft.startTime == time("08:00"))
        #expect(draft.endDate == date("2026-10-08"))
        #expect(draft.endTime == time("08:00"))
        #expect(draft.spanLabel == "2d")
    }

    @Test func fromTodayThroughALaterDayStartsAtTheNextHalfHour() {
        let draft = draft(at: "10:12", on: "2026-09-28", through: "2026-09-29")
        #expect(draft.startTime == time("10:30"))
        #expect(draft.endDate == date("2026-09-29"))
        #expect(draft.endTime == time("10:30"))
    }

    @Test func throughTheSameDayLastsAnHour() {
        let draft = draft(at: "10:12", on: "2026-10-06", through: "2026-10-06")
        #expect(draft.endDate == date("2026-10-06"))
        #expect(draft.endTime == time("09:00"))
    }

    @Test func untimedAcrossSeveralDaysSitsOnTheFirstForTheDefaultLength() {
        var draft = draft(at: "10:12", on: "2026-10-06", through: "2026-10-08")
        draft.title = "Hackathon"
        draft.isTimed = false
        guard case let .event(.unplaced(startDate, minutes), _)? = draft.payload() else {
            Issue.record("Expected an unplaced event")
            return
        }
        #expect(startDate == date("2026-10-06"))
        #expect(minutes == CalendarItemDraft.defaultUntimedMinutes)
    }

    // MARK: - Blank times

    @Test func blankTimesKeepTodaysDateEvenLateInTheDay() {
        let draft = draft(at: "23:45", blankTimes: true)
        #expect(draft.startDate == date("2026-09-28"))
        #expect(draft.endDate == date("2026-09-28"))
        #expect(draft.startTime == nil)
        #expect(draft.endTime == nil)
        #expect(draft.endError == nil)
    }

    @Test func anEventLeftBlankIsSavedAsUntimed() {
        var draft = draft(blankTimes: true)
        draft.title = "Call bank"
        #expect(draft.payload() == .event(
            .unplaced(startDate: date("2026-09-28"), durationMinutes: 30), EventContent(title: "Call bank")))
    }

    @Test func oneTimeWithoutTheOtherIsAnError() {
        var draft = draft(blankTimes: true)
        draft.title = "Call bank"
        draft.moveStart(time: time("09:00"))
        #expect(draft.endError == "Add an end time.")
        #expect(!draft.isValid)

        draft.endTime = time("10:00")
        #expect(draft.isValid)
        #expect(draft.spanLabel == "1h")

        draft.startTime = nil
        #expect(draft.endError == "Add a start time.")
        #expect(!draft.isValid)
    }

    @Test func blankTimesCannotSpanSeveralDays() {
        var draft = draft(blankTimes: true)
        draft.title = "Hackathon"
        draft.endDate = date("2026-09-30")
        #expect(draft.endError != nil)
        #expect(!draft.isValid)
    }

    @Test func aCloudNeedsBothTimes() {
        var draft = draft(.cloud, blankTimes: true)
        draft.title = "Study"
        #expect(!draft.isValid)
        #expect(draft.previewPayload() == nil)
        draft.startTime = time("09:00")
        draft.endTime = time("10:00")
        #expect(draft.isValid)
    }

    @Test func movingABlankStartDateCarriesTheEndDate() {
        var draft = draft(blankTimes: true)
        draft.moveStart(date: date("2026-10-02"))
        #expect(draft.endDate == date("2026-10-02"))
        #expect(draft.endError == nil)
    }

    // MARK: - Moving the start

    @Test func movingTheStartKeepsTheLength() {
        var draft = draft(at: "10:12")
        draft.endTime = time("12:00")
        draft.moveStart(time: time("14:00"))
        #expect(draft.startTime == time("14:00"))
        #expect(draft.endTime == time("15:30"))
        #expect(draft.spanLabel == "1h 30m")
    }

    @Test func movingTheStartPastMidnightMovesTheEndDate() {
        var draft = draft(at: "10:12")
        draft.moveStart(time: time("23:30"))
        #expect(draft.endDate == date("2026-09-29"))
        #expect(draft.endTime == time("00:30"))
    }

    // MARK: - Validity

    @Test func aTitleIsRequired() {
        var draft = draft(.task)
        #expect(!draft.isValid)
        draft.title = "   "
        #expect(!draft.isValid)
        draft.title = "Email ethics office"
        #expect(draft.isValid)
    }

    @Test func anEndNotAfterTheStartIsAnErrorForEventsAndClouds() {
        for type in [CalendarItemDraft.ItemType.event, .cloud] {
            var draft = draft(type)
            draft.title = "Writing"
            draft.endTime = draft.startTime
            #expect(draft.endError != nil)
            #expect(!draft.isValid)
            #expect(draft.spanLabel == nil)

            draft.endTime = time("23:00")
            #expect(draft.endError == nil)
            #expect(draft.isValid)
        }
    }

    @Test func anUntimedEventIgnoresItsEndAndNeedsAWholeNumberOfMinutes() {
        var draft = draft(.event)
        draft.title = "Read methods chapter"
        draft.isTimed = false
        draft.endTime = draft.startTime
        #expect(draft.isValid)

        for typed in ["abc", "0", "-5", "1.5"] {
            draft.durationText = typed
            #expect(draft.durationError != nil)
            #expect(!draft.isValid)
        }
        draft.durationText = "90"
        #expect(draft.isValid)
    }

    // MARK: - Moving by minutes

    @Test func movingTheStartCarriesTheEndOverMidnight() {
        var draft = draft(.event, at: "22:40")
        draft.shiftStart(byMinutes: 60)
        #expect(draft.startDate == date("2026-09-29"))
        #expect(draft.startTime == time("00:00"))
        #expect(draft.endTime == time("01:00"))
        #expect(draft.spanMinutes == 60)
    }

    @Test func movingTheEndLeavesTheStart() {
        var draft = draft(.event)
        draft.shiftEnd(byMinutes: -15)
        #expect(draft.startTime == time("10:30"))
        #expect(draft.endTime == time("11:15"))
    }

    @Test func retypingAClearedStartStillCarriesTheEnd() {
        var draft = draft(.event)
        draft.clearStartTime()
        #expect(draft.endError == "Add a start time.")
        draft.moveStart(time: time("15:00"))
        #expect(draft.endTime == time("16:00"))
    }

    @Test func aClearedStartForgetsTheLengthOnceTheEndIsChanged() {
        var draft = draft(.event)
        draft.clearStartTime()
        draft.endTime = time("18:00")
        draft.moveStart(time: time("15:00"))
        #expect(draft.endTime == time("18:00"))
    }

    @Test func aTimedEventNeedsBothTimesUnlessItOpenedBlank() {
        var draft = draft(.event)
        draft.title = "Talk"
        draft.clearStartTime()
        draft.endTime = nil
        #expect(draft.endError == "Add start and end times.")
        #expect(!draft.isValid)
    }

    @Test func aDueTimeMovesOnlyOnceThereIsOne() {
        var draft = draft(.task)
        draft.shiftDue(byMinutes: 15)
        #expect(draft.dueTime == nil)
        draft.dueTime = time("00:05")
        draft.shiftDue(byMinutes: -15)
        #expect(draft.dueTime == time("23:50"))
        #expect(draft.startDate == date("2026-09-27"))
        #expect(draft.endDate == date("2026-09-27"))
    }

    // MARK: - Overlapping clouds

    private func cloud(_ title: String, _ start: String, _ end: String) -> Block {
        let day = date("2026-09-28")
        return block(.cloud(CloudTime(startDate: day, startTime: time(start), endDate: day, endTime: time(end),
                                      timezone: zone), CloudContent(title: title)))
    }

    @Test func aCloudFindsTheEarliestOneItOverlapsBeforeItHasATitle() {
        var draft = draft(.cloud)
        draft.endTime = time("14:00")
        let blocks = [cloud("Later", "13:00", "15:00"), cloud("Study", "09:00", "11:00")]
        #expect(draft.clashingCloud(in: blocks)?.calendarTitle == "Study")

        draft.moveStart(time: time("15:00"))
        #expect(draft.clashingCloud(in: blocks) == nil)
    }

    @Test func onlyCloudsClashAndOnlyWithUsableTimes() {
        let blocks = [cloud("Study", "09:00", "18:00")]
        #expect(draft(.event).clashingCloud(in: blocks) == nil)
        var cloud = draft(.cloud)
        cloud.endTime = time("10:00")
        #expect(cloud.clashingCloud(in: blocks) == nil)
    }

    // MARK: - The block

    @Test func aTaskWithoutATimeIsUnplaced() {
        var draft = draft(.task)
        draft.title = "  Ch. 1 draft "
        draft.color = .coral

        #expect(draft.payload(timeZone: zone) == .task(
            .unplaced(date: date("2026-09-28")),
            TaskContent(title: "Ch. 1 draft", color: "#ff7480")))
    }

    @Test func aTaskWithATimeIsPlacedInTheZone() {
        var draft = draft(.task)
        draft.title = "Email ethics office"
        draft.dueTime = time("17:00")
        draft.notes = "Re: amendment"

        #expect(draft.payload(timeZone: zone) == .task(
            .placed(date: date("2026-09-28"), time: time("17:00"), timezone: zone),
            TaskContent(title: "Email ethics office", description: "Re: amendment")))
    }

    @Test func aTimedEventIsPlacedAndBlankFieldsAreLeftOut() {
        var draft = draft(.event)
        draft.title = "Supervisor meeting"
        draft.location = "  "

        #expect(draft.payload(timeZone: zone) == .event(
            .placed(startDate: date("2026-09-28"), startTime: time("10:30"),
                    endDate: date("2026-09-28"), endTime: time("11:30"), timezone: zone),
            EventContent(title: "Supervisor meeting")))
    }

    @Test func anUntimedEventKeepsItsDateAndDurationOnly() {
        var draft = draft(.event)
        draft.title = "Draft figures"
        draft.isTimed = false

        #expect(draft.payload(timeZone: zone) == .event(
            .unplaced(startDate: date("2026-09-28"), durationMinutes: 30),
            EventContent(title: "Draft figures")))

        draft.durationText = "120"
        #expect(draft.payload(timeZone: zone) == .event(
            .unplaced(startDate: date("2026-09-28"), durationMinutes: 120),
            EventContent(title: "Draft figures")))
    }

    @Test func aCloudStoresOnlyAColourPickedForIt() {
        var draft = draft(.cloud)
        draft.title = "Writing time"

        guard case let .cloud(_, content)? = draft.payload(timeZone: zone) else {
            Issue.record("expected a cloud")
            return
        }
        #expect(content.color == nil)

        draft.color = .rose
        guard case let .cloud(_, picked)? = draft.payload(timeZone: zone) else {
            Issue.record("expected a cloud")
            return
        }
        #expect(picked.color == "#ff8b94")
    }

    @Test func anInvalidDraftMakesNoBlock() {
        #expect(draft(.event).payload() == nil)
    }

    @Test func switchingTypeKeepsTheSharedFieldsAndTheOthersWait() {
        var draft = draft(.event)
        draft.title = "Writing"
        draft.notes = "Chapter 2"
        draft.color = .salmon
        draft.location = "Library"

        draft.type = .task
        draft.type = .cloud

        #expect(draft.title == "Writing")
        #expect(draft.notes == "Chapter 2")
        #expect(draft.color == .salmon)
        #expect(draft.location == "Library")
    }

    // MARK: - Drawing it before it is saved

    @Test func previewNamesAnUntitledDraftAndSkipsABrokenOne() {
        var draft = draft(.event)
        guard case let .event(_, content)? = draft.previewPayload() else {
            Issue.record("expected an event preview")
            return
        }
        #expect(content.title == "New event")
        #expect(draft.payload() == nil)

        draft.endTime = draft.startTime
        draft.endDate = draft.startDate
        #expect(draft.previewPayload() == nil)
    }

    // MARK: - Editing

    private func block(_ payload: BlockPayload) -> Block {
        Block(ownerID: UUID(), parentID: project, payload: payload, updatedAt: Date())
    }

    @Test func editingADraftRoundTripsEveryPayload() throws {
        let day = date("2026-10-06")
        let payloads: [BlockPayload] = [
            .task(.unplaced(date: day), TaskContent(title: "Call", color: "#ff8b94", description: "Re: fees")),
            .task(.placed(date: day, time: time("17:00"), timezone: zone), TaskContent(title: "Email")),
            .event(.placed(startDate: day, startTime: time("14:30"), endDate: day, endTime: time("15:30"), timezone: zone),
                   EventContent(title: "Slides", description: "Draft", location: "Library")),
            .event(.unplaced(startDate: day, durationMinutes: 90), EventContent(title: "Read")),
            .cloud(CloudTime(startDate: day, startTime: time("13:00"), endDate: day, endTime: time("17:00"),
                             timezone: zone),
                   CloudContent(title: "Writing", color: "#ffd3b6", location: "Home")),
        ]
        for payload in payloads {
            let draft = try #require(CalendarItemDraft(editing: block(payload)))
            #expect(draft.projectID == project)
            #expect(draft.payload() == payload)
        }
    }

    @Test func onlyCalendarBlocksCanBeEdited() {
        #expect(CalendarItemDraft(editing: block(.text(TextContent(text: "Hi")))) == nil)
        #expect(CalendarItemDraft(editing: Block(ownerID: UUID(), payload: .task(.unplaced(date: date("2026-10-06")),
                                                                              TaskContent(title: "Orphan")),
                                                 updatedAt: Date())) == nil)
    }

    @Test func aColourNoLongerInThePaletteSurvivesAnEdit() throws {
        let payload = BlockPayload.cloud(
            CloudTime(startDate: date("2026-10-06"), startTime: time("13:00"), endDate: date("2026-10-06"),
                      endTime: time("17:00"), timezone: zone),
            CloudContent(title: "Writing", color: "#123456"))
        var draft = try #require(CalendarItemDraft(editing: block(payload)))
        #expect(draft.color == nil)
        #expect(draft.colorName(projectTitle: "Thesis") == "Custom")
        #expect(draft.payload() == payload)

        draft.color = .sky
        #expect(draft.colorName(projectTitle: "Thesis") == "Sky")
        draft.color = nil
        #expect(draft.colorHex == nil)
        #expect(draft.colorName(projectTitle: "Thesis") == "Same as Thesis")
    }

    @Test func anUntimedEventMadeTimedStaysOnItsDayAndKeepsItsLength() throws {
        let payload = BlockPayload.event(.unplaced(startDate: date("2020-10-06"), durationMinutes: 90),
                                         EventContent(title: "Read"))
        var draft = try #require(CalendarItemDraft(editing: block(payload)))
        draft.isTimed = true
        #expect(draft.startDate == date("2020-10-06"))
        #expect(draft.startTime == time("08:00"))
        #expect(draft.endDate == date("2020-10-06"))
        #expect(draft.endTime == time("09:30"))
    }

    @Test func aCloudBeingEditedClashesWithOthersOnly() throws {
        func cloud(_ start: String, _ end: String) -> Block {
            block(.cloud(CloudTime(startDate: date("2026-10-06"), startTime: time(start), endDate: date("2026-10-06"),
                                   endTime: time(end), timezone: zone), CloudContent(title: start)))
        }
        let (edited, other) = (cloud("13:00", "14:00"), cloud("15:00", "16:00"))
        var draft = try #require(CalendarItemDraft(editing: edited))
        #expect(draft.clashingCloud(in: [other]) == nil)
        draft.endTime = time("15:30")
        #expect(draft.clashingCloud(in: [other])?.id == other.id)
    }
}
