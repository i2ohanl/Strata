//
//  CalendarPreview.swift
//  Strata
//

import SwiftUI

/// The calendar preview down the right of the create-item popup: a
/// scrolling view of the days the new item covers, with the chosen
/// project's existing events, tasks and clouds on a real clock — so the gap
/// between one thing ending at 2pm and the next starting at 4pm is two
/// hours tall — and the item being created among them, in a white border.
///
/// Read-only; it only shows what is already there so the new item can be
/// fitted around it. Scrolls to the item's start when it appears and when
/// the start moves.
struct CalendarPreview: View {
    let blocks: [Block]
    /// The chosen project's stored colour, for anything without its own (§4).
    let projectColor: String?
    let draft: CalendarItemDraft

    /// The draft's stand-in block keeps one id, so it isn't redrawn as a
    /// new thing on every keystroke.
    @State private var draftID = UUID()
    @State private var position = ScrollPosition()

    /// An hour of context above the start when it scrolls into view.
    private static let hoursAbove = 1
    // Redrawn each minute, and "today" and "now" both read from that one
    // tick, as in the rail, so the "now" line moves and can't disagree
    // with which day is today.
    var body: some View {
        TimelineView(.everyMinute) { context in
            preview(today: CalendarDate(context.date), now: ClockTime(context.date))
        }
    }

    private func preview(today: CalendarDate, now: ClockTime) -> some View {
        let shown = blocks + preview
        let target = scrollTarget

        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(draft.previewDays, id: \.self) { day in
                    CalendarPreviewDay(layout: CalendarPreviewLayout(blocks: shown, on: day),
                                projectColor: projectColor,
                                draftID: draftID,
                                now: day == today ? now : nil)
                }
            }
            .padding(.horizontal, 12)
        }
        // Margins, not padding, so scrolling to an hour stops a little
        // below the top edge and its label isn't cut off.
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

    /// The draft as a block among the others, once it makes sense to draw.
    private var preview: [Block] {
        guard let payload = draft.previewPayload(projectColor: projectColor) else { return [] }
        return [Block(id: draftID, ownerID: draftID, payload: payload, updatedAt: Date())]
    }

    /// What to bring to the top: just above where the item starts, or
    /// `nil` for the very top — the start day's untimed things — when it
    /// has no time.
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
