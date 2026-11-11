//
//  MonthItemPill.swift
//  Strata
//

import SwiftUI

struct MonthItemPill: View {
    static let height: CGFloat = 18
    static let edgeOverhang: CGFloat = 3

    let slot: MonthWeekLayout.Slot
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            if case let .task(_, content) = slot.entry.block.payload {
                Image(systemName: content.done ? "checkmark.circle.fill" : "circle")
            }
            if !slot.continuesFromPrevious {
                Text(slot.entry.block.calendarTitle)
                    .strikethrough(isDone)
                    .lineLimit(1)
            }
        }
        .font(.caption)
        .foregroundStyle(color)
        .opacity(isDone ? .firm : nil)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, minHeight: Self.height, maxHeight: Self.height, alignment: .leading)
        .background(color.opacity(.soft), in: shape)
        .padding(.leading, slot.continuesFromPrevious ? -Self.edgeOverhang : 0)
        .padding(.trailing, slot.continuesToNext ? -Self.edgeOverhang : 0)
    }

    private var shape: UnevenRoundedRectangle {
        let round = Self.height / 2
        return UnevenRoundedRectangle(
            topLeadingRadius: slot.continuesFromPrevious ? 0 : round,
            bottomLeadingRadius: slot.continuesFromPrevious ? 0 : round,
            bottomTrailingRadius: slot.continuesToNext ? 0 : round,
            topTrailingRadius: slot.continuesToNext ? 0 : round)
    }

    private var isDone: Bool {
        if case let .task(_, content) = slot.entry.block.payload { content.done } else { false }
    }
}
