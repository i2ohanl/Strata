//
//  MonthPillStack.swift
//  Strata
//

import SwiftUI

struct MonthPillStack: View {
    private static let pillSpacing: CGFloat = 2

    let slots: [MonthWeekLayout.Slot?]
    let project: (Block) -> ProjectContent?
    let color: (Block) -> Color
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
            .padding(.top, Self.pillSpacing)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }
}
