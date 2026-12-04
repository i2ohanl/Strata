//
//  MonthCalendarView.swift
//  Strata
//

import SwiftUI

struct MonthCalendarView<NewItemForm: View>: View {
    let blocks: [Block]
    let projects: [Block]
    let style: MonthViewStyle
    let onSelectItem: (Block) -> Void
    let onToggleTaskDone: (Block) -> Void
    /// The day a new item is being created on; double-clicking a day sets it.
    @Binding var newItemDay: CalendarDate?
    @ViewBuilder let newItemForm: (CalendarDate) -> NewItemForm

    @State private var shownMonth = CalendarDate(Date()).firstOfMonth
    @State private var hover = CalendarItemHover()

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
                ForEach(grid.weeks, id: \.first) { week in
                    let layout = MonthWeekLayout(entriesByDay: week.map { entries.entries(on: $0) })
                    HStack(spacing: 0) {
                        ForEach(week.indices, id: \.self) { column in
                            let day = week[column]
                            switch style {
                            case .pills:
                                MonthDayCell(day: day, isInMonth: grid.isInMonth(day), isToday: day == today,
                                             passedFraction: passage.passedFraction(of: MonthFillBands.window, on: day)) {
                                    MonthPillStack(
                                        slots: layout.rowsByDay[column], color: color(for:), hover: hover,
                                        onSelect: onSelectItem, onToggleDone: onToggleTaskDone)
                                }
                                .onTapGesture(count: 2) { newItemDay = day }
                                .background { newItemPopover(on: day, column: column) }
                            case .fill:
                                let dayEvents = CalendarPreviewLayout(blocks: events, on: day, within: MonthFillBands.window)
                                let dayTasks = CalendarPreviewLayout(blocks: tasks, on: day, within: MonthFillBands.window)
                                MonthDayCell(
                                    day: day, isInMonth: grid.isInMonth(day), isToday: day == today,
                                    passedFraction: passage.passedFraction(of: MonthFillBands.window, on: day),
                                    hiddenCount: [dayEvents, dayTasks].map { $0.untimed.count + $0.outsideWindow.count }
                                        .reduce(0, +)
                                ) {
                                    MonthFillBands(
                                        events: dayEvents, tasks: dayTasks,
                                        color: color(for:), hover: hover, onSelect: onSelectItem)
                                }
                                .onTapGesture(count: 2) { newItemDay = day }
                                .background { newItemPopover(on: day, column: column) }
                            }
                        }
                    }
                    Divider().overlay(.gridLine)
                }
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
                isPresented: Binding(get: { newItemDay == day }, set: { if !$0 { newItemDay = nil } }),
                arrowEdge: column < 4 ? .trailing : .leading
            ) {
                newItemForm(day)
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
