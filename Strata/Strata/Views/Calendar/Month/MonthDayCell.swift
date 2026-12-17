//
//  MonthDayCell.swift
//  Strata
//

import SwiftUI

struct MonthDayCell<Items: View>: View {
    let day: CalendarDate
    let isInMonth: Bool
    let isToday: Bool
    /// From 0 to 1, hatched from the leading edge.
    let passedFraction: Double
    var hiddenCount = 0
    /// The items fill the whole day, and the number sits over them on a solid chip.
    var labelFloatsOverItems = false
    @ViewBuilder let items: Items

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
            Text(day.day == 1 ? day.formatted("dMMM") : "\(day.day)")
                .font(.title3)
                .foregroundStyle(isToday ? AnyShapeStyle(.tint) : isInMonth ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
                .padding(.horizontal, 8)
                .frame(minWidth: 28, minHeight: 28)
                .background {
                    if labelFloatsOverItems {
                        RoundedRectangle(cornerRadius: 6).fill(.windowSurface).padding(.horizontal, 3).padding(.vertical, 2)
                    }
                }
        }
        .padding(.trailing, 3)
        .frame(height: 28)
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
