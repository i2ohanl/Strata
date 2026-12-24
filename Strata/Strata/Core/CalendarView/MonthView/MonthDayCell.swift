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
