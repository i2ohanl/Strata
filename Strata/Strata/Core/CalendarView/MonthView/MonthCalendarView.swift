//
//  MonthCalendarView.swift
//  Strata
//

import SwiftUI

struct MonthCalendarView<NewItemForm: View>: View {
    let blocks: [Block]
    let projects: [Block]
    let style: MonthViewStyle
    let allowsDayOverview: Bool
    let onSelectItem: (Block) -> Void
    let onToggleTaskDone: (Block) -> Void
    /// Double-clicking a day, or dragging across several, sets it.
    @Binding var newItemDays: NewItemDays?
    @ViewBuilder let newItemForm: (NewItemDays) -> NewItemForm

    @State private var shownMonth = CalendarDate(Date()).firstOfMonth
    @State private var hover = CalendarItemHover()
    @State private var weeksSize = CGSize.zero

    var body: some View {
        TimelineView(.everyMinute) { context in
            let today = CalendarDate(context.date)
            let passage = DayPassage(today: today, now: ClockTime(context.date))
            let grid = MonthGrid(containing: shownMonth)
            let entries = MonthDayEntries(blocks: blocks, grid: grid)
            let events = blocks.filter { if case .event = $0.payload { true } else { false } }
            let tasks = blocks.filter { if case .task = $0.payload { true } else { false } }

            VStack(spacing: 0) {
                header(today: today)
                weekdayRow
                Divider().overlay(.gridLine)
                VStack(spacing: 0) {
                    ForEach(grid.weeks, id: \.first) { week in
                        let layout = MonthWeekLayout(entriesByDay: week.map { entries.entries(on: $0) })
                        HStack(spacing: 0) {
                            ForEach(week.indices, id: \.self) { column in
                                let day = week[column]
                                switch style {
                                case .pills:
                                    MonthDayCell(day: day, isInMonth: grid.isInMonth(day), isToday: day == today,
                                                 passedFraction: passage.passedFraction(of: MonthDayWindow.minutes, on: day)) {
                                        MonthPillStack(
                                            slots: layout.rowsByDay[column], color: color(for:), hover: hover,
                                            onSelect: onSelectItem, onToggleDone: onToggleTaskDone)
                                    }
                                    .onTapGesture(count: 2) { newItemDays = NewItemDays(on: day) }
                                    .background { newItemPopover(on: day, column: column) }
                                case .fill:
                                    let dayEvents = CalendarPreviewLayout(blocks: events, on: day, within: MonthDayWindow.minutes)
                                    let dayTasks = CalendarPreviewLayout(blocks: tasks, on: day, within: MonthDayWindow.minutes)
                                    MonthDayCell(
                                        day: day, isInMonth: grid.isInMonth(day), isToday: day == today,
                                        passedFraction: passage.passedFraction(of: MonthDayWindow.minutes, on: day),
                                        hiddenCount: [dayEvents, dayTasks].map { $0.untimed.count + $0.outsideWindow.count }
                                            .reduce(0, +),
                                        labelFloatsOverItems: true
                                    ) {
                                        MonthFillBands(
                                            events: dayEvents, tasks: dayTasks,
                                            color: color(for:), hover: hover, onSelect: onSelectItem)
                                    }
                                    .onTapGesture(count: 2) { newItemDays = NewItemDays(on: day) }
                                    .background { newItemPopover(on: day, column: column) }
                                }
                            }
                        }
                        Divider().overlay(.gridLine)
                    }
                }
                .onGeometryChange(for: CGSize.self) { $0.size } action: { weeksSize = $0 }
                .gesture(newItemDrag(across: grid.weeks))
                .modifier(DayOverviewPeek(
                    isEnabled: allowsDayOverview && newItemDays == nil,
                    weeks: grid.weeks,
                    overview: { day in
                        DayOverview(layout: DayOverviewLayout(blocks: blocks, on: day), color: color(for:),
                                    now: day == today ? ClockTime(context.date) : nil)
                    }))
            }
        }
    }

    private func header(today: CalendarDate) -> some View {
        HStack(spacing: 8) {
            (Text(shownMonth.formatted("MMMM")).fontWeight(.bold) + Text(" ") + Text(shownMonth.formatted("y")))
                .font(.largeTitle)
            Spacer()
            Button { shownMonth = shownMonth.addingMonths(-1) } label: { Image(systemName: "chevron.left") }
                .accessibilityLabel("Previous month")
            Button("Today") { shownMonth = today.firstOfMonth }
            Button { shownMonth = shownMonth.addingMonths(1) } label: { Image(systemName: "chevron.right") }
                .accessibilityLabel("Next month")
        }
        .buttonStyle(HoverButtonStyle())
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var weekdayRow: some View {
        HStack(spacing: 0) {
            ForEach(Calendar.current.shortWeekdaySymbols, id: \.self) { name in
                Text(name)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, 14)
            }
        }
        .padding(.bottom, 6)
    }

    /// Points from the day towards the middle of the month, so the popover covers the far side, not the edge.
    private func newItemPopover(on day: CalendarDate, column: Int) -> some View {
        Color.clear
            .popover(
                isPresented: Binding(get: { settledNewItemDays?.anchor == day }, set: { if !$0 { newItemDays = nil } }),
                arrowEdge: column < 4 ? .trailing : .leading
            ) {
                if let days = settledNewItemDays { newItemForm(days) }
            }
    }

    private var settledNewItemDays: NewItemDays? {
        newItemDays?.isSettled == true ? newItemDays : nil
    }

    /// Only a drag that reaches another day counts; one that stays on its day does nothing.
    private func newItemDrag(across weeks: [[CalendarDate]]) -> some Gesture {
        func days(_ value: DragGesture.Value, isSettled: Bool) -> NewItemDays? {
            let geometry = MonthWeeksGeometry(weeks: weeks, size: weeksSize)
            let days = NewItemDays(dragFrom: geometry.day(at: value.startLocation),
                                   to: geometry.day(at: value.location), isSettled: isSettled)
            return days.isSingleDay ? nil : days
        }
        return DragGesture(minimumDistance: 4)
            .onChanged { value in
                guard settledNewItemDays == nil else { return }
                newItemDays = days(value, isSettled: false)
            }
            .onEnded { value in
                guard settledNewItemDays == nil else { return }
                newItemDays = days(value, isSettled: true)
            }
    }

    private func project(for block: Block) -> ProjectContent? {
        let project = projects.first { $0.id == block.parentID }
        guard case let .project(content)? = project?.payload else { return nil }
        return content
    }

    private func color(for block: Block) -> Color {
        block.displayColor(projectColor: project(for: block)?.color)
    }
}

private struct MonthDayCell<Items: View>: View {
    let day: CalendarDate
    let isInMonth: Bool
    let isToday: Bool
    /// From 0 to 1, hatched from the leading edge.
    let passedFraction: Double
    var hiddenCount = 0
    /// The items fill the whole day, and the number sits over them.
    var labelFloatsOverItems = false
    @ViewBuilder let items: Items

    /// The same gap above and to the right of the number's square, whether or not today's is drawn.
    private static var numberInset: CGFloat { 5 }
    private static var numberSquareSize: CGFloat { 24 }

    var body: some View {
        Group {
            if labelFloatsOverItems {
                fullHeightItems.overlay(alignment: .top) { dayLabel }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    dayLabel
                    fullHeightItems
                }
            }
        }
        .padding(.horizontal, 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .topTrailing) { dayNumber }
        .overlay { DayStreakBadges(day: day) }
        .streakBadgeDropTarget(on: day)
        .background { elapsedHatch }
        .background(alignment: .leading) { Rectangle().fill(.gridLine).frame(width: 1) }
        .contentShape(Rectangle())
    }

    private var fullHeightItems: some View {
        items.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    @ViewBuilder
    private var elapsedHatch: some View {
        if passedFraction > 0 {
            GeometryReader { geometry in
                Hatching(color: .elapsedHatch)
                    .frame(width: geometry.size.width * passedFraction)
            }
        }
    }

    private var dayLabel: some View {
        HStack {
            if hiddenCount > 0 { hiddenBadge }
            Spacer()
        }
        .frame(height: 28)
    }

    private var dayNumber: some View {
        Text(day.day == 1 ? day.formatted("dMMM") : "\(day.day)")
            .font(.title3)
            .foregroundStyle(isToday ? AnyShapeStyle(.onLightFill) : isInMonth ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
            .fixedSize()
            .padding(.horizontal, 3)
            .frame(minWidth: Self.numberSquareSize, minHeight: Self.numberSquareSize)
            .background {
                if isToday { RoundedRectangle(cornerRadius: 7).fill(.todayChip) }
            }
            .padding([.top, .trailing], Self.numberInset)
            .allowsHitTesting(false)
    }

    private var hiddenBadge: some View {
        Text("+\(hiddenCount)")
            .font(.caption2.bold())
            .monospacedDigit()
            .foregroundStyle(.onDarkFill)
            .padding(.horizontal, 5)
            .frame(minWidth: 18, minHeight: 18)
            .background(.hiddenItemsBadge, in: Capsule())
            .accessibilityLabel("\(hiddenCount) not shown")
    }
}
