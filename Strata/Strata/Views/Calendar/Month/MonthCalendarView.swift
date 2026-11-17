//
//  MonthCalendarView.swift
//  Strata
//

import SwiftUI

struct MonthCalendarView: View {
    let blocks: [Block]
    let projects: [Block]
    let onSelectItem: (Block) -> Void
    let onToggleTaskDone: (Block) -> Void

    @State private var shownMonth = CalendarDate(Date()).firstOfMonth

    var body: some View {
        TimelineView(.everyMinute) { context in
            let today = CalendarDate(context.date)
            let grid = MonthGrid(containing: shownMonth)
            let entries = MonthDayEntries(blocks: blocks, grid: grid)

            VStack(spacing: 0) {
                header(today: today)
                weekdayRow
                Divider().overlay(.gridLine)
                ForEach(grid.weeks, id: \.first) { week in
                    let layout = MonthWeekLayout(entriesByDay: week.map { entries.entries(on: $0) })
                    HStack(spacing: 0) {
                        ForEach(week.indices, id: \.self) { column in
                            MonthDayCell(
                                day: week[column], isInMonth: grid.isInMonth(week[column]),
                                isToday: week[column] == today,
                                slots: layout.rowsByDay[column], project: project(for:), color: color(for:), onSelect: onSelectItem,
                                onToggleDone: onToggleTaskDone)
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

    private func project(for block: Block) -> ProjectContent? {
        let project = projects.first { $0.id == block.parentID }
        guard case let .project(content)? = project?.payload else { return nil }
        return content
    }

    private func color(for block: Block) -> Color {
        block.displayColor(projectColor: project(for: block)?.color)
    }
}
