//
//  MonthFillBand.swift
//  Strata
//

import SwiftUI

struct MonthFillBand: View {
    private static let cornerRadius: CGFloat = 2
    private static let borderWidth: CGFloat = 1

    let entry: BlockOnDay
    let color: Color
    let hover: CalendarItemHover
    let isCutAtStart: Bool
    let isCutAtEnd: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            shape
                .fill(color.opacity(entry.isTask ? nil : .soft))
                .overlay {
                    if isCutAtStart || isCutAtEnd { Hatching(color: color.opacity(.medium)).clipShape(shape) }
                }
                .overlay(shape.fill(hover.isHovered(entry.id) ? .hoverHighlight : .clear))
                .overlay {
                    // Pushed past a cut edge, so the clip leaves that side open.
                    shape.strokeBorder(color, lineWidth: Self.borderWidth)
                        .padding(.leading, isCutAtStart ? -Self.borderWidth : 0)
                        .padding(.trailing, isCutAtEnd ? -Self.borderWidth : 0)
                }
                .clipShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(entry.block.calendarTitle)
        .opacity(isDone ? .firm : nil)
        .onHover { hover.setHovered($0, entry.id) }
        .pointerStyle(.link)
    }

    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: isCutAtStart ? 0 : Self.cornerRadius,
            bottomLeadingRadius: isCutAtStart ? 0 : Self.cornerRadius,
            bottomTrailingRadius: isCutAtEnd ? 0 : Self.cornerRadius,
            topTrailingRadius: isCutAtEnd ? 0 : Self.cornerRadius)
    }

    private var isDone: Bool {
        if case let .task(_, content) = entry.block.payload { content.done } else { false }
    }
}
