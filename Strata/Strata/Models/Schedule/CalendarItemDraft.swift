//
//  CalendarItemDraft.swift
//  Strata
//

import Foundation

/// A calendar item being filled in, before it is a block: the state behind
/// the create-item popup, and its rules — what each type starts with, when
/// it is valid, and the block it becomes.
///
/// One draft holds the fields of all three types. Switching type changes
/// which of them are used, and nothing is lost by switching back: title,
/// project, colour and notes are shared, and the rest simply wait.
nonisolated struct CalendarItemDraft: Equatable {
    enum ItemType: CaseIterable, Sendable {
        case task, event, cloud

        var label: String {
            switch self {
            case .task: "Task"
            case .event: "Event"
            case .cloud: "Cloud"
            }
        }
    }

    /// What an untimed event lasts when its duration is left blank — the
    /// length the upcoming rail already draws an untimed row at.
    static let defaultUntimedMinutes = 30

    var type: ItemType
    var title = ""
    var projectID: UUID
    /// A colour chosen for this item alone; `nil` follows the project (§4).
    var color: ProjectPalette?
    var notes = ""

    /// A task's due date, or where an event or cloud starts.
    var startDate: CalendarDate
    /// A task's optional time of day.
    var dueTime: ClockTime?

    /// Event only: off makes it untimed, with a start date and a duration.
    /// A cloud is always placed (§4), so this is ignored for one.
    var isTimed = true
    var startTime: ClockTime
    var endDate: CalendarDate
    var endTime: ClockTime
    /// An untimed event's minutes, as typed. Blank means the default.
    var durationText = ""
    var location = ""
    /// The zone an edited item was placed in, kept when it is saved again.
    /// New items use the current zone.
    var timeZone: TimeZoneID = .current

    /// Today, with events and clouds starting at the next half hour and
    /// lasting an hour, and tasks with no time.
    init(type: ItemType = .task, projectID: UUID, now: Date = Date(), in timeZone: TimeZone = .current) {
        self.type = type
        self.projectID = projectID

        let today = CalendarDate(now, in: timeZone)
        let clock = ClockTime(now, in: timeZone)
        let nextHalfHour = (clock.minutesSinceMidnight / 30 + 1) * 30
        let start = Self.instant(today, ClockTime(hour: 0, minute: 0)!) + nextHalfHour
        let (startDate, startTime) = Self.split(start)
        let (endDate, endTime) = Self.split(start + 60)

        self.startDate = startDate
        self.startTime = startTime
        self.endDate = endDate
        self.endTime = endTime
    }

    /// A draft holding an existing event, task or cloud, to edit it. `nil`
    /// for any other type of block.
    init?(editing block: Block) {
        guard let projectID = block.parentID else { return nil }
        self.init(projectID: projectID)

        switch block.kind {
        case let .task(time, content):
            type = .task
            title = content.title
            color = content.color.flatMap(ProjectPalette.init(hex:))
            notes = content.description ?? ""
            switch time {
            case let .placed(date, clock, zone):
                startDate = date
                dueTime = clock
                timeZone = zone
            case let .unplaced(date):
                startDate = date
                dueTime = nil
            }

        case let .event(time, content):
            type = .event
            title = content.title
            color = content.color.flatMap(ProjectPalette.init(hex:))
            notes = content.description ?? ""
            location = content.location ?? ""
            switch time {
            case let .placed(startDate, startTime, endDate, endTime, zone):
                isTimed = true
                self.startDate = startDate
                self.startTime = startTime
                self.endDate = endDate
                self.endTime = endTime
                timeZone = zone
            case let .unplaced(startDate, minutes):
                isTimed = false
                self.startDate = startDate
                durationText = String(minutes)
            }

        case let .cloud(time, content):
            type = .cloud
            title = content.title
            color = content.color.flatMap(ProjectPalette.init(hex:))
            notes = content.description ?? ""
            location = content.location ?? ""
            startDate = time.startDate
            startTime = time.startTime
            endDate = time.endDate
            endTime = time.endTime
            timeZone = time.timezone

        case .note, .todo, .text, .header2, .project:
            return nil
        }
    }

    // MARK: - Moving the start

    /// Moves the start and carries the end with it, so the length stays
    /// what it was — changing when something starts doesn't shorten it.
    mutating func moveStart(date: CalendarDate? = nil, time: ClockTime? = nil) {
        let span = spanMinutes
        startDate = date ?? startDate
        startTime = time ?? startTime
        (endDate, endTime) = Self.split(Self.instant(startDate, startTime) + span)
    }

    // MARK: - Validity

    /// Minutes from start to end; zero or less when the end isn't after it.
    var spanMinutes: Int {
        Self.instant(endDate, endTime) - Self.instant(startDate, startTime)
    }

    /// "1h", "1h 30m" — the live readout beside the end time. `nil` while
    /// the end isn't after the start.
    var spanLabel: String? {
        spanMinutes > 0 ? Self.label(minutes: spanMinutes) : nil
    }

    /// Whether the start and end are placed on the clock: true for a cloud
    /// always, and for an event unless it is untimed.
    var isPlacedSpan: Bool {
        switch type {
        case .task: false
        case .event: isTimed
        case .cloud: true
        }
    }

    /// Shown under ENDS while the end isn't after the start.
    var endError: String? {
        isPlacedSpan && spanMinutes <= 0 ? "Must end after it starts." : nil
    }

    /// An untimed event's duration: the default when blank, `nil` when what
    /// was typed isn't a whole number of minutes above zero.
    var untimedMinutes: Int? {
        let trimmed = durationText.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return Self.defaultUntimedMinutes }
        guard let minutes = Int(trimmed), minutes > 0 else { return nil }
        return minutes
    }

    var durationError: String? {
        type == .event && !isTimed && untimedMinutes == nil ? "Enter a number of minutes." : nil
    }

    var isValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && endError == nil && durationError == nil
    }

    // MARK: - The block

    /// The block this draft becomes, or `nil` while it isn't valid.
    ///
    /// Blank notes and location are left out rather than stored empty, as
    /// elsewhere (§4: absent, not null). `projectColor` is the stored
    /// colour of the chosen project, which a cloud takes when it has none
    /// of its own — §4 has a cloud normally carry its colour, where an
    /// event or task follows the project's.
    func kind(projectColor: String?, timeZone zone: TimeZoneID? = nil) -> BlockKind? {
        guard isValid else { return nil }

        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let notes = Self.nonBlank(notes)
        let location = Self.nonBlank(location)
        let own = color?.hex
        let timeZone = zone ?? self.timeZone

        switch type {
        case .task:
            let time: TaskTime = dueTime.map { .placed(date: startDate, time: $0, timezone: timeZone) }
                ?? .unplaced(date: startDate)
            return .task(time, TaskContent(title: title, color: own, description: notes))

        case .event:
            let time: EventTime = isTimed
                ? .placed(startDate: startDate, startTime: startTime,
                          endDate: endDate, endTime: endTime, timezone: timeZone)
                : .unplaced(startDate: startDate, durationMinutes: untimedMinutes ?? Self.defaultUntimedMinutes)
            return .event(time, EventContent(title: title, color: own, description: notes, location: location))

        case .cloud:
            let time = CloudTime(startDate: startDate, startTime: startTime,
                                 endDate: endDate, endTime: endTime, timezone: timeZone)
            return .cloud(time, CloudContent(title: title, color: own ?? projectColor,
                                             description: notes, location: location))
        }
    }

    // MARK: - The calendar preview

    /// The most days the popup's calendar preview will draw for one span.
    static let maxCalendarPreviewDays = 31

    /// The days the popup's calendar preview shows: the one a task or untimed event
    /// is on, or every day a placed span touches — just the start day while
    /// the end isn't after the start.
    var previewDays: [CalendarDate] {
        guard isPlacedSpan, spanMinutes > 0 else { return [startDate] }
        let days = CalendarPreviewLayout.days(from: startDate, to: endDate)
        // A span ending at midnight sharp doesn't touch its last day.
        let touched = endTime.minutesSinceMidnight == 0 ? Array(days.dropLast()) : days
        return Array(touched.prefix(Self.maxCalendarPreviewDays))
    }

    /// The draft as a block to draw on the calendar preview, before it can be
    /// created: a blank title reads as "New event" and the like. `nil`
    /// while the times or duration don't make sense.
    func previewKind(projectColor: String?, timeZone: TimeZoneID? = nil) -> BlockKind? {
        guard endError == nil, durationError == nil else { return nil }
        var preview = self
        if Self.nonBlank(title) == nil { preview.title = "New \(type.label.lowercased())" }
        return preview.kind(projectColor: projectColor, timeZone: timeZone)
    }

    private static func nonBlank(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    // MARK: - Minutes on one line

    // A date and a time are kept apart in storage (§5), but adding an hour
    // or measuring a span is simplest on a single count of minutes.

    private static let epoch = CalendarDate(year: 2000, month: 1, day: 1)!

    private static func instant(_ date: CalendarDate, _ time: ClockTime) -> Int {
        date.days(since: epoch) * 1440 + time.minutesSinceMidnight
    }

    private static func split(_ instant: Int) -> (CalendarDate, ClockTime) {
        let days = Int((Double(instant) / 1440).rounded(.down))
        let minutes = instant - days * 1440
        return (epoch.adding(days: days), ClockTime(hour: minutes / 60, minute: minutes % 60)!)
    }

    private static func label(minutes: Int) -> String {
        let parts = [(minutes / 1440, "d"), (minutes % 1440 / 60, "h"), (minutes % 60, "m")]
        return parts.filter { $0.0 > 0 }.map { "\($0.0)\($0.1)" }.joined(separator: " ")
    }
}
