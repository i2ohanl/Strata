//
//  ItemDialogFocus.swift
//  Strata
//

import Foundation

/// Everything Tab stops at in the item dialog and the month's popover. A task's due date and time are `startDate` and `startTime`.
nonisolated enum ItemDialogFocus: DialogStop {
    case tabs, title, timed, startDate, startTime, endDate, endTime, length
    case project, color, location, notes, cancel, confirm, delete
    /// In the question Delete asks.
    case keep, confirmDelete

    /// While Delete asks its question, only its two buttons.
    static let deletionStops: [Self] = [.confirmDelete, .keep]

    /// An item being edited keeps its type and project, so it has no stops for them.
    static func stops(for draft: CalendarItemDraft, isEditing: Bool = false) -> [Self] {
        let when: [Self] = switch draft.type {
        case .task: [.startDate, .startTime]
        case .event: [.timed] + (draft.isTimed ? span : [.startDate, .length])
        case .cloud: span
        }
        let location: [Self] = draft.type == .task ? [] : [.location]
        return [.title] + when + (isEditing ? [] : [.project]) + [.color] + location
            + [.notes, .cancel, .confirm, isEditing ? .delete : .tabs]
    }

    /// The field that keeps the draft from being saved.
    static func firstProblem(in draft: CalendarItemDraft, clashingWith cloud: Block? = nil) -> Self? {
        if draft.title.trimmedOrNil == nil { return .title }
        if draft.durationError != nil { return .length }
        if draft.endError != nil { return draft.startTime == nil ? .startTime : .endTime }
        return draft.isValid && cloud == nil ? nil : .startTime
    }

    private static let span: [Self] = [.startDate, .startTime, .endDate, .endTime]
}
