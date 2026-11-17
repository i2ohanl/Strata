//
//  MonthDayCell.swift
//  Strata
//

import SwiftUI

struct MonthDayCell: View {
    private static let numberRowHeight: CGFloat = 28
    private static let pillSpacing: CGFloat = 2

    let day: CalendarDate
    let isInMonth: Bool
    let isToday: Bool
    let slots: [MonthWeekLayout.Slot?]
    let project: (Block) -> ProjectContent?
    let color: (Block) -> Color
    let onSelect: (Block) -> Void
    let onToggleDone: (Block) -> Void

    var body: some View {
        GeometryReader { proxy in
            let capacity = max(0, Int((proxy.size.height - Self.numberRowHeight)
                / (MonthItemPill.height + Self.pillSpacing)))
            let shown = slots.count > capacity ? max(0, capacity - 1) : slots.count
            let hidden = slots.dropFirst(shown).compactMap { $0 }.count

            VStack(alignment: .leading, spacing: Self.pillSpacing) {
                dayLabel
                ForEach(0..<shown, id: \.self) { row in
                    if let slot = slots[row] {
                        MonthItemPill(
                            slot: slot, project: project(slot.entry.block), color: color(slot.entry.block),
                            onSelect: { onSelect(slot.entry.block) },
                            onToggleDone: { onToggleDone(slot.entry.block) })
                        // Keyed by block, so hover state stays with the item rather than the row.
                        .id(slot.entry.id)
                    } else {
                        Color.clear.frame(height: MonthItemPill.height)
                    }
                }
                if hidden > 0 {
                    Text("+\(hidden) more")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 3)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .background(alignment: .leading) { Rectangle().fill(.gridLine).frame(width: 1) }
    }

    private var dayLabel: some View {
        HStack {
            Spacer()
            Text(day.day == 1 ? day.formatted("dMMM") : "\(day.day)")
                .font(.title3)
                .foregroundStyle(isToday ? AnyShapeStyle(.onDarkFill) : isInMonth ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
                .padding(.horizontal, 8)
                .frame(minWidth: 28, minHeight: 28)
                .background(isToday ? Color.todayMarker : .clear, in: Capsule())
        }
        .padding(.trailing, 3)
        .frame(height: Self.numberRowHeight)
    }
}
