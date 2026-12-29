//
//  CalendarItemDraft.swift
//  Strata
//

import Foundation

/// One draft holds the fields of all three types, so switching type and back loses nothing.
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

    static let defaultUntimedMinutes = RailScale.minutesPerTaskRow
    private static let halfHourMinutes = 30
    private static let defaultSpanMinutes = 60
    private static let otherDayStart = ClockTime(hour: 8, minute: 0)!

    var type: ItemType
    var title = ""
    var projectID: UUID
    /// As stored, so a colour no longer in the palette is kept until another is picked. `nil` follows the project.
    var colorHex: String?
    var notes = ""

    var startDate: CalendarDate
    var dueTime: ClockTime?

    /// Event only; a cloud is always placed, so this is ignored for one.
    var isTimed = true
    /// Blank only when `allowsBlankTimes`; an event left blank is saved as untimed.
    var startTime: ClockTime?
    var endDate: CalendarDate { didSet { clearedSpan = nil } }
    var endTime: ClockTime? { didSet { clearedSpan = nil } }
    /// The length from before the start was cleared, so typing a new start still carries the end along.
    private var clearedSpan: Int?
    let allowsBlankTimes: Bool
    var durationText = ""
    var location = ""
    /// Kept from the item being edited; new items use the current zone.
    var timeZone: TimeZoneID = .current

    /// Today starts at the next half hour; any other `day` at 08:00.
    /// Through a later `lastDay`, it ends at the same time on that day, otherwise an hour on.
    init(type: ItemType = .task, projectID: UUID, on day: CalendarDate? = nil, through lastDay: CalendarDate? = nil,
         blankTimes: Bool = false, now: Date = Date(), in timeZone: TimeZone = .current) {
        self.type = type
        self.projectID = projectID
        allowsBlankTimes = blankTimes

        let today = CalendarDate(now, in: timeZone)
        if blankTimes {
            startDate = day ?? today
            endDate = lastDay ?? startDate
            return
        }

        let start: Int
        if let day, day != today {
            start = day.minutesSinceEpoch(at: Self.otherDayStart)
        } else {
            let clock = ClockTime(now, in: timeZone)
            let nextHalfHour = (clock.minutesSinceMidnight / Self.halfHourMinutes + 1) * Self.halfHourMinutes
            start = today.minutesSinceEpoch(at: ClockTime(hour: 0, minute: 0)!) + nextHalfHour
        }
        let (startDate, startTime) = CalendarDate.dateAndTime(atMinutesSinceEpoch: start)
        let daysAcross = day.flatMap { day in lastDay.map { $0.days(since: day) } } ?? 0
        let span = daysAcross > 0 ? daysAcross * ClockTime.minutesPerDay : Self.defaultSpanMinutes
        let (endDate, endTime) = CalendarDate.dateAndTime(atMinutesSinceEpoch: start + span)

        self.startDate = startDate
        self.startTime = startTime
        self.endDate = endDate
        self.endTime = endTime
    }

    init?(editing block: Block) {
        guard let projectID = block.parentID else { return nil }
        self.init(projectID: projectID)

        switch block.payload {
        case let .task(time, content):
            type = .task
            title = content.title
            colorHex = content.color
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
            colorHex = content.color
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
                setTimesForLater(on: startDate, lasting: minutes)
                durationText = String(minutes)
            }

        case let .cloud(time, content):
            type = .cloud
            title = content.title
            colorHex = content.color
            notes = content.description ?? ""
            location = content.location ?? ""
            startDate = time.startDate
            startTime = time.startTime
            endDate = time.endDate
            endTime = time.endTime
            timeZone = time.timezone

        default:
            return nil
        }
    }

    /// The times an untimed event starts from if it is made timed.
    private mutating func setTimesForLater(on day: CalendarDate, lasting minutes: Int) {
        startTime = CalendarItemDraft(projectID: projectID, on: day).startTime
        startDate = day
        guard let startTime else { return }
        (endDate, endTime) = CalendarDate.dateAndTime(
            atMinutesSinceEpoch: day.minutesSinceEpoch(at: startTime) + minutes)
    }

    // MARK: - Colour

    /// `nil` for a colour that isn't in the palette, too.
    var color: ColorPalette? {
        get { colorHex.flatMap(ColorPalette.init(hex:)) }
        set { colorHex = newValue?.hex }
    }

    func colorName(projectTitle: String) -> String {
        guard colorHex != nil else { return "Same as \(projectTitle)" }
        return color?.name ?? "Custom"
    }

    // MARK: - Moving the start

    /// Carries the end along, so the length is unchanged.
    mutating func moveStart(date: CalendarDate? = nil, time: ClockTime? = nil) {
        let span = spanMinutes ?? clearedSpan
        let daysMoved = date?.days(since: startDate) ?? 0
        startDate = date ?? startDate
        startTime = time ?? startTime
        if let span, let startTime {
            (endDate, endTime) = CalendarDate.dateAndTime(
                atMinutesSinceEpoch: startDate.minutesSinceEpoch(at: startTime) + span)
        } else {
            endDate = endDate.adding(days: daysMoved)
        }
    }

    mutating func clearStartTime() {
        clearedSpan = spanMinutes ?? clearedSpan
        startTime = nil
    }

    /// Carries the end along, over midnight too. Does nothing while there is no start time.
    mutating func shiftStart(byMinutes minutes: Int) {
        guard let startTime else { return }
        let moved = CalendarDate.dateAndTime(atMinutesSinceEpoch: startDate.minutesSinceEpoch(at: startTime) + minutes)
        moveStart(date: moved.0, time: moved.1)
    }

    mutating func shiftEnd(byMinutes minutes: Int) {
        guard let endTime else { return }
        (endDate, self.endTime) = CalendarDate.dateAndTime(
            atMinutesSinceEpoch: endDate.minutesSinceEpoch(at: endTime) + minutes)
    }

    mutating func shiftDue(byMinutes minutes: Int) {
        guard let dueTime else { return }
        let moved = CalendarDate.dateAndTime(atMinutesSinceEpoch: startDate.minutesSinceEpoch(at: dueTime) + minutes)
        moveStart(date: moved.0)
        self.dueTime = moved.1
    }

    // MARK: - Validity

    /// `nil` while either time is blank.
    var spanMinutes: Int? {
        guard let startTime, let endTime else { return nil }
        return endDate.minutesSinceEpoch(at: endTime) - startDate.minutesSinceEpoch(at: startTime)
    }

    var spanLabel: String? {
        spanMinutes.flatMap { $0 > 0 ? Self.durationLabel(minutes: $0) : nil }
    }

    /// `nil` when the item has no time.
    var shownStartTime: ClockTime? {
        isPlacedSpan ? startTime : type == .task ? dueTime : nil
    }

    var isPlacedSpan: Bool {
        switch type {
        case .task: false
        case .event: isTimed
        case .cloud: true
        }
    }

    var endError: String? {
        guard isPlacedSpan else { return nil }
        if let spanMinutes { return spanMinutes <= 0 ? "Must end after it starts." : nil }
        if startTime != nil { return "Add an end time." }
        if endTime != nil { return "Add a start time." }
        if endDate != startDate { return "Add times to span several days." }
        return allowsBlankTimes ? nil : "Add start and end times."
    }

    var untimedDurationMinutes: Int? {
        let trimmed = durationText.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return Self.defaultUntimedMinutes }
        guard let minutes = Int(trimmed), minutes > 0 else { return nil }
        return minutes
    }

    var durationError: String? {
        type == .event && !isTimed && untimedDurationMinutes == nil ? "Enter a number of minutes." : nil
    }

    var isValid: Bool {
        !title.trimmed.isEmpty
            && endError == nil && durationError == nil
            && !(type == .cloud && spanMinutes == nil)
    }

    /// The earliest cloud this one would overlap; `nil` for other types, or while the times aren't usable.
    func clashingCloud(in blocks: [Block]) -> Block? {
        guard case let .cloud(time, _)? = previewPayload() else { return nil }
        return blocks
            .compactMap { block -> (block: Block, start: Int)? in
                guard case let .cloud(other, _) = block.payload, time.overlaps(other) else { return nil }
                return (block, other.startDate.minutesSinceEpoch(at: other.startTime))
            }
            .min { $0.start < $1.start }?.block
    }

    // MARK: - The block

    /// Blank notes and location are omitted rather than stored empty.
    /// An item with no colour of its own stores none, and follows its project.
    func payload(timeZone zone: TimeZoneID? = nil) -> BlockPayload? {
        guard isValid else { return nil }

        let title = title.trimmed
        let notes = notes.trimmedOrNil
        let location = location.trimmedOrNil
        let timeZone = zone ?? self.timeZone

        switch type {
        case .task:
            let time: TaskTime = dueTime.map { .placed(date: startDate, time: $0, timezone: timeZone) }
                ?? .unplaced(date: startDate)
            return .task(time, TaskContent(title: title, color: colorHex, description: notes))

        case .event:
            let time: EventTime = if isTimed, let startTime, let endTime {
                .placed(startDate: startDate, startTime: startTime,
                        endDate: endDate, endTime: endTime, timezone: timeZone)
            } else {
                .unplaced(startDate: startDate, durationMinutes: untimedDurationMinutes ?? Self.defaultUntimedMinutes)
            }
            return .event(time, EventContent(title: title, color: colorHex, description: notes, location: location))

        case .cloud:
            guard let startTime, let endTime else { return nil }
            let time = CloudTime(startDate: startDate, startTime: startTime,
                                 endDate: endDate, endTime: endTime, timezone: timeZone)
            return .cloud(time, CloudContent(title: title, color: colorHex,
                                             description: notes, location: location))
        }
    }

    // MARK: - Drawing it before it is saved

    func previewPayload(timeZone: TimeZoneID? = nil) -> BlockPayload? {
        guard endError == nil, durationError == nil else { return nil }
        var preview = self
        if title.trimmedOrNil == nil { preview.title = "New \(type.label.lowercased())" }
        return preview.payload(timeZone: timeZone)
    }

    // MARK: - Labels

    private static func durationLabel(minutes: Int) -> String {
        let parts = [(minutes / ClockTime.minutesPerDay, "d"),
                     (minutes % ClockTime.minutesPerDay / ClockTime.minutesPerHour, "h"),
                     (minutes % ClockTime.minutesPerHour, "m")]
        return parts.filter { $0.0 > 0 }.map { "\($0.0)\($0.1)" }.joined(separator: " ")
    }
}
