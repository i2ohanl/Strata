//
//  NewItemPopover.swift
//  Strata
//

import SwiftUI

/// The month view's form for a new item: the item dialog without its timeline. The popover itself is the card.
struct NewItemPopover: View {
    let projects: ItemProjects
    /// Every project's items, hidden ones too, as a cloud can't overlap any other.
    let blocks: [Block]
    var onCancel: () -> Void
    var onSave: (_ payload: BlockPayload, _ projectID: UUID) throws -> Void
    var onDraftChange: (CalendarItemDraft) -> Void

    @State private var draft: CalendarItemDraft
    @State private var error: String?
    /// The field whose menu or pop-out is showing.
    @State private var openField: ItemDialogFocus?
    @FocusState private var focus: ItemDialogFocus?

    private static let width: CGFloat = 404
    /// Tall enough for every type, so switching tabs never moves the buttons.
    private static let minHeight: CGFloat = 428
    private static let inset: CGFloat = 18

    init(projects: [Block], blocks: [Block], draft: CalendarItemDraft,
         onCancel: @escaping () -> Void,
         onSave: @escaping (_ payload: BlockPayload, _ projectID: UUID) throws -> Void,
         onDraftChange: @escaping (CalendarItemDraft) -> Void) {
        self.projects = ItemProjects(blocks: projects)
        self.blocks = blocks
        self.onCancel = onCancel
        self.onSave = onSave
        self.onDraftChange = onDraftChange
        _draft = State(initialValue: draft)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ItemDialogTopRow(draft: $draft,
                             projectColor: Color(stored: projects.content(of: draft.projectID)?.color), focus: $focus)
                // Set in by the track's own padding, so the first tab's box lines up with the title.
                .padding(.leading, Self.inset - 3)
                .padding(.trailing, Self.inset)
                .padding(.vertical, 14)

            NewItemBand(draft: $draft, color: projects.color(of: draft), inset: Self.inset, focus: $focus)

            VStack(alignment: .leading, spacing: 14) {
                DialogProblem(shownError)
                ItemForm(draft: $draft, projects: projects, metrics: .popover, notesLines: 3,
                         focus: $focus, openField: $openField)
            }
            .padding(.horizontal, Self.inset)
            .padding(.top, 18)

            Spacer(minLength: 24)

            ItemDialogFooter(typeName: draft.type.name, save: save, onCancel: onCancel)
                .padding([.trailing, .bottom], 14)
        }
        .frame(width: Self.width)
        .frame(minHeight: Self.minHeight)
        .fixedSize(horizontal: false, vertical: true)
        // In a popover, Return in a text field doesn't reach the default button.
        .onSubmit(save.run)
        .onChange(of: draft, initial: true) { _, draft in
            error = nil
            onDraftChange(draft)
        }
        .dialogFocus($focus, stops: ItemDialogFocus.stops(for: draft), openField: $openField)
    }

    private var save: ItemDialogSave {
        ItemDialogSave(draft: $draft, clashingCloud: { clashingCloud }, focus: $focus, error: $error, onSave: onSave)
    }

    private var clashingCloud: Block? { draft.clashingCloud(in: blocks) }

    private var shownError: String? {
        error ?? clashingCloud.map(CalendarItemDraft.overlapMessage(with:))
    }
}

/// Edge to edge: solid, muted for a cloud, a line for a task, and dashed while there is no time.
private struct NewItemBand: View {
    @Binding var draft: CalendarItemDraft
    let color: Color
    let inset: CGFloat
    let focus: FocusState<ItemDialogFocus?>.Binding

    private static let height: CGFloat = 56

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            ItemBandTitle(draft: $draft, color: color, size: .popover, focus: focus)
            if let note {
                Text(note)
                    .font(.system(size: 13, weight: .medium))
                    .lineLimit(1)
            }
        }
        .foregroundStyle(isSolid ? AnyShapeStyle(color.onFill) : AnyShapeStyle(.primary))
        .padding(.horizontal, inset)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: Self.height, alignment: .leading)
        .background(fill)
        // Solid underneath a muted band, as in the item dialog.
        .background(draft.type == .cloud && !isUntimedSpan ? .windowSurface : .clear)
        .overlay(alignment: .top) { topEdge }
        .overlay(alignment: .bottom) {
            if isUntimedSpan { dashes }
        }
    }

    private var isUntimedSpan: Bool { draft.type != .task && draft.shownStartTime == nil }

    private var isSolid: Bool { draft.type == .event && !isUntimedSpan }

    private var note: String? {
        draft.isPlacedSpan && draft.startTime == nil ? "Add times" : draft.daysLabel
    }

    private var fill: Color {
        if draft.type == .task { return .clear }
        if isUntimedSpan { return color.opacity(.faint) }
        return draft.type == .cloud ? color.opacity(.soft) : color
    }

    @ViewBuilder
    private var topEdge: some View {
        if draft.type == .task {
            if draft.dueTime == nil {
                dashes
            } else {
                color.frame(height: 3)
            }
        } else if isUntimedSpan {
            dashes
        }
    }

    private var dashes: some View { DashedLine(color: color) }
}

#Preview {
    let store = try! ProjectStore(database: try! AppDatabase.inMemory())
    try! store.createProject(title: "Run Club", color: .coral, description: "")
    return NewItemPopover(
        projects: store.projects, blocks: [],
        draft: CalendarItemDraft(type: .event, projectID: store.projects[0].id, on: CalendarDate("2026-12-07")!),
        onCancel: {}, onSave: { _, _ in }, onDraftChange: { _ in })
        .preferredColorScheme(.dark)
}
