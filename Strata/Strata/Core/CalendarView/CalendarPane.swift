//
//  CalendarPane.swift
//  Strata
//

import SwiftUI

/// The month with hidden projects left out, and the item being created drawn in it.
struct CalendarPane: View {
    @Environment(ProjectStore.self) private var store

    let items: [Block]
    let style: MonthViewStyle
    let allowsNewItem: Bool
    let allowsDayOverview: Bool
    @Binding var newItemDays: NewItemDays?
    var onSelectItem: (Block) -> Void
    var onToggleTaskDone: (Block) -> Void
    var onCreateItem: (_ payload: BlockPayload, _ projectID: UUID) throws -> Void

    @State private var newItemDraft: CalendarItemDraft?
    /// One id for the placeholder, so it isn't redrawn as a new item on every keystroke.
    @State private var newItemPlaceholderID = UUID()

    var body: some View {
        MonthCalendarView(
            blocks: shownItems + newItemPlaceholder,
            projects: store.projects,
            style: style,
            allowsDayOverview: allowsDayOverview,
            onSelectItem: { if $0.id != newItemPlaceholderID { onSelectItem($0) } },
            onToggleTaskDone: { if $0.id != newItemPlaceholderID { onToggleTaskDone($0) } },
            newItemDays: Binding(
                get: { newItemDays },
                set: { days in
                    guard days == nil || !store.projects.isEmpty, allowsNewItem else { return }
                    newItemDays = days
                    if days == nil { newItemDraft = nil }
                }),
            newItemForm: newItemForm(on:))
    }

    private var shownItems: [Block] {
        items.filter { block in
            block.parentID.map { !store.hiddenCalendarProjectIDs.contains($0) } ?? true
        }
    }

    @ViewBuilder
    private func newItemForm(on days: NewItemDays) -> some View {
        if let project = store.newItemProject {
            CalendarItemDialog(
                projects: store.projects, initialProjectID: project.id, type: .event,
                day: days.first, through: days.last, blankTimes: days.hasBlankTimes,
                presentation: .anchored,
                calendarBlocks: { _ in [] },
                onCancel: closeNewItem,
                onSave: { payload, projectID in
                    try onCreateItem(payload, projectID)
                    closeNewItem()
                },
                onDraftChange: { newItemDraft = $0 })
        }
    }

    /// The new item drawn in the month as it will look, until it is created or dropped.
    /// While a drag is under way there is no form yet, so the draft comes from the dragged days.
    private var newItemPlaceholder: [Block] {
        let dragDraft = newItemDays.flatMap { days in
            store.newItemProject.map {
                CalendarItemDraft(type: .event, projectID: $0.id, on: days.first, through: days.last,
                                  blankTimes: days.hasBlankTimes)
            }
        }
        guard let draft = newItemDraft ?? dragDraft,
              case let .project(content)? = store.projects.first(where: { $0.id == draft.projectID })?.payload,
              let payload = draft.previewPayload(projectColor: content.color)
        else { return [] }
        return [Block(id: newItemPlaceholderID, ownerID: newItemPlaceholderID, parentID: draft.projectID,
                      payload: payload, updatedAt: Date())]
    }

    private func closeNewItem() {
        newItemDays = nil
        newItemDraft = nil
    }
}
