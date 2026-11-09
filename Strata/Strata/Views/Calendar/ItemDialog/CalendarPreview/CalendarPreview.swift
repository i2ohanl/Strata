//
//  CalendarPreview.swift
//  Strata
//

import SwiftUI

/// Read-only; scrolls to the item's start when it appears and when the start moves.
struct CalendarPreview: View {
    let blocks: [Block]
    let projectColor: String?
    let draft: CalendarItemDraft

    /// The draft's stand-in block keeps one id, so it isn't redrawn as a new thing on every keystroke.
    @State private var draftID = UUID()
    @State private var position = ScrollPosition()

    private static let hoursAbove = 1
    // Redrawn each minute; "today" and "now" read from one tick, so the "now" line
    // can't disagree with which day is today.
    var body: some View {
        TimelineView(.everyMinute) { context in
            scrollingDays(today: CalendarDate(context.date), now: ClockTime(context.date))
        }
    }

    private func scrollingDays(today: CalendarDate, now: ClockTime) -> some View {
        let allBlocks = blocks + draftBlocks
        let target = scrollTarget

        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(draft.previewDays, id: \.self) { day in
                    CalendarPreviewDay(layout: CalendarPreviewLayout(blocks: allBlocks, on: day),
                                projectColor: projectColor,
                                draftID: draftID,
                                now: day == today ? now : nil)
                }
            }
            .padding(.horizontal, 12)
        }
        // Margins, not padding, so scrolling to an hour stops below the top edge and its label isn't cut off.
        .contentMargins(.vertical, 16, for: .scrollContent)
        .scrollPosition($position)
        .task(id: target) {
            if let target {
                position.scrollTo(id: target, anchor: .top)
            } else {
                position.scrollTo(edge: .top)
            }
        }
    }

    private var draftBlocks: [Block] {
        guard let payload = draft.previewPayload(projectColor: projectColor) else { return [] }
        return [Block(id: draftID, ownerID: draftID, payload: payload, updatedAt: Date())]
    }

    /// `nil` scrolls to the very top, where the start day's untimed things are.
    private var scrollTarget: String? {
        let time: ClockTime? = switch draft.type {
        case .task: draft.dueTime
        case .event: draft.isTimed ? draft.startTime : nil
        case .cloud: draft.startTime
        }
        guard let time else { return nil }
        return CalendarPreviewDay.hourID(draft.startDate, max(time.hour - Self.hoursAbove, 0))
    }
}
