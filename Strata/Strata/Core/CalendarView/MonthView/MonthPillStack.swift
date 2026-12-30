//
//  MonthPillStack.swift
//  Strata
//

import SwiftUI

struct MonthPillStack: View {
    private static let pillSpacing: CGFloat = 2

    let slots: [MonthWeekLayout.Slot?]
    let color: (Block) -> Color
    let hover: CalendarItemHover
    let onSelect: (Block) -> Void
    let onToggleDone: (Block) -> Void

    var body: some View {
        GeometryReader { proxy in
            let capacity = max(0, Int(proxy.size.height / (MonthItemPill.height + Self.pillSpacing)))
            let shown = slots.count > capacity ? max(0, capacity - 1) : slots.count
            let hidden = slots.dropFirst(shown).compactMap { $0 }.count

            VStack(alignment: .leading, spacing: Self.pillSpacing) {
                ForEach(0..<shown, id: \.self) { row in
                    if let slot = slots[row] {
                        MonthItemPill(
                            slot: slot, color: color(slot.entry.block), hover: hover,
                            onSelect: { onSelect(slot.entry.block) },
                            onToggleDone: { onToggleDone(slot.entry.block) })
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
            .padding(.top, Self.pillSpacing)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }
}

private struct MonthItemPill: View {
    static let height: CGFloat = 18
    static let edgeOverhang: CGFloat = 3

    let slot: MonthWeekLayout.Slot
    let color: Color
    let hover: CalendarItemHover
    let onSelect: () -> Void
    let onToggleDone: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            if case let .task(_, content) = slot.entry.block.payload {
                doneToggle(isDone: content.done)
            }
            Button(action: onSelect) {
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
        .background {
            shape.fill(.windowSurface)
            shape.fill(color.opacity(.soft))
        }
        .overlay(shape.fill(hover.isHovered(slot.entry.id) ? .hoverHighlight : .clear).allowsHitTesting(false))
        .padding(.leading, slot.continuesFromPrevious ? -Self.edgeOverhang : 0)
        .padding(.trailing, slot.continuesToNext ? -Self.edgeOverhang : 0)
        .onHover { hover.setHovered($0, slot.entry.id) }
        .pointerStyle(.link)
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
