//
//  MonthItemPill.swift
//  Strata
//

import SwiftUI

struct MonthItemPill: View {
    static let height: CGFloat = 18
    static let edgeOverhang: CGFloat = 3

    let slot: MonthWeekLayout.Slot
    let project: ProjectContent?
    let color: Color
    let onSelect: () -> Void
    let onToggleDone: () -> Void

    @State private var isHovered = false
    @State private var isShowingCard = false

    var body: some View {
        HStack(spacing: 4) {
            if case let .task(_, content) = slot.entry.block.payload {
                doneToggle(isDone: content.done)
            }
            Button {
                isShowingCard = false
                onSelect()
            } label: {
                Text(slot.continuesFromPrevious ? "" : slot.entry.block.calendarTitle)
                    .strikethrough(isDone)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(slot.entry.block.calendarTitle)
        }
        .font(.caption)
        .foregroundStyle(color)
        .opacity(isDone ? .firm : nil)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, minHeight: Self.height, maxHeight: Self.height, alignment: .leading)
        .background(color.opacity(.soft), in: shape)
        .overlay(shape.fill(isHovered ? .hoverHighlight : .clear).allowsHitTesting(false))
        .padding(.leading, slot.continuesFromPrevious ? -Self.edgeOverhang : 0)
        .padding(.trailing, slot.continuesToNext ? -Self.edgeOverhang : 0)
        .onHover { hovering in
            isHovered = hovering
            if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
        .restingHoverCard(isHovered: isHovered, isShowing: $isShowingCard, entry: slot.entry, project: project)
    }

    private func doneToggle(isDone: Bool) -> some View {
        Button(action: onToggleDone) {
            Circle()
                .fill(isDone ? color : .clear)
                .overlay(Circle().strokeBorder(color, lineWidth: 1.5))
                .overlay {
                    if isDone {
                        Image(systemName: "checkmark")
                            .font(.system(size: 7, weight: .bold))
                            .foregroundStyle(.onLightFill)
                    }
                }
                .frame(width: 11, height: 11)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Done")
        .accessibilityValue(isDone ? "On" : "Off")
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
