//
//  TimelineItemDialog.swift
//  Strata
//

import SwiftUI

/// Creates or edits an event, task or cloud, drawn as a band in its place among every project's items that day.
struct TimelineItemDialog: View {
    let projects: ItemProjects
    let loadBlocks: () -> [Block]
    var onCancel: () -> Void
    var onSave: (_ payload: BlockPayload, _ projectID: UUID) throws -> Void
    let editing: Block?
    var onDelete: () throws -> Void

    @State private var draft: CalendarItemDraft
    @State private var blocks: [Block] = []
    @State private var error: String?
    @State private var isConfirmingDelete = false
    /// The field whose menu or pop-out is showing.
    @State private var openField: ItemDialogFocus?
    @FocusState private var focus: ItemDialogFocus?

    private static let size = CGSize(width: 800, height: 500)
    private static let bandTop = ItemTimelineLayout.bandTop
    private static let formLeading = DialogMetrics.sideColumnWidth + DialogMetrics.formInset

    init(projects: [Block], initialProjectID: UUID, type: CalendarItemDraft.ItemType = .task,
         editing: Block? = nil,
         loadBlocks: @escaping () -> [Block], onCancel: @escaping () -> Void,
         onSave: @escaping (_ payload: BlockPayload, _ projectID: UUID) throws -> Void,
         onDelete: @escaping () throws -> Void = {}) {
        self.projects = ItemProjects(blocks: projects)
        self.loadBlocks = loadBlocks
        self.onCancel = onCancel
        self.onSave = onSave
        self.editing = editing
        self.onDelete = onDelete
        _draft = State(initialValue: editing.flatMap(CalendarItemDraft.init(editing:))
            ?? CalendarItemDraft(type: type, projectID: initialProjectID))
    }

    var body: some View {
        ZStack {
            // Also swallows clicks, so nothing beneath is reachable.
            Color.scrim
                .ignoresSafeArea()

            dialog
        }
        .onAppear { blocks = loadBlocks().filter { $0.id != editing?.id } }
        .onChange(of: draft) { error = nil }
        // Once the buttons have changed places, as focus can't go to one that isn't there yet.
        .onChange(of: isConfirmingDelete) { _, isConfirming in focus = isConfirming ? .confirmDelete : .delete }
        .dialogFocus($focus, stops: stops, openField: $openField)
    }

    private var stops: [ItemDialogFocus] {
        isConfirmingDelete ? ItemDialogFocus.deletionStops
            : ItemDialogFocus.stops(for: draft, isEditing: editing != nil)
    }

    private var dialog: some View {
        let layout = ItemTimelineLayout(blocks: blocks, draft: draft, height: Self.size.height)
        return ZStack(alignment: .topLeading) {
            ItemTimeline(layout: layout, title: timelineTitle(layout.scale),
                         untimed: draft.shownStartTime == nil
                             ? ItemTimelineLayout.untimed(blocks, on: draft.startDate) : nil,
                         clashingID: clashingCloud?.id, color: projects.color(of:))

            ItemDialogTopRow(draft: $draft, isEditing: editing != nil,
                             projectColor: Color(stored: projects.content(of: draft.projectID)?.color), focus: $focus)
                // Set in by the track's own padding, so the first tab's box lines up with the title.
                .padding(.leading, Self.formLeading - 3)
                .padding(.trailing, DialogMetrics.trailingInset)
                .padding(.top, DialogMetrics.topRowTop)

            band(layout)
                // A long item hangs below this, rather than stretching the dialog.
                .frame(height: DialogMetrics.bandHeight, alignment: .top)
                .padding(.top, Self.bandTop)

            VStack(alignment: .leading, spacing: 0) {
                notice(layout.unnamedOverlaps)
                // Fewer lines of notes when lowered, so the buttons keep their place.
                ItemForm(draft: $draft, projects: projects, isEditing: editing != nil, metrics: .dialog,
                         notesLines: hasNotice(layout) ? 2 : 3, focus: $focus, openField: $openField)
                    .padding(.top, hasNotice(layout) ? 18 : 24)
                    .padding(.trailing, DialogMetrics.trailingInset)
                Spacer(minLength: 0)
                footer
            }
            .padding(.leading, Self.formLeading)
            .padding(.top, Self.bandTop + DialogMetrics.bandHeight)
        }
        // The question is the only thing to answer while it shows.
        .allowsHitTesting(!isConfirmingDelete)
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
        .overlay(alignment: .bottomTrailing) {
            if isConfirmingDelete {
                DeleteQuestion(typeName: draft.type.name, focus: $focus, onKeep: { isConfirmingDelete = false }, onDelete: delete)
                    .frame(width: Self.size.width - DialogMetrics.sideColumnWidth)
            }
        }
        .background(.thickMaterial, in: DialogMetrics.cardShape)
        .clipShape(DialogMetrics.cardShape)
        .shadow(color: .dropShadow, radius: 24, y: 8)
    }

    @ViewBuilder
    private var footer: some View {
        if !isConfirmingDelete {
            ItemDialogFooter(typeName: draft.type.name, save: save, onCancel: onCancel,
                             onDelete: { isConfirmingDelete = true })
                .padding(.trailing, 20)
                .padding(.bottom, 18)
        }
    }

    private var save: ItemDialogSave {
        ItemDialogSave(draft: $draft, clashingCloud: { clashingCloud }, isEditing: editing != nil, focus: $focus,
                       error: $error, onSave: onSave)
    }

    private var itemColor: Color { projects.color(of: draft) }

    // MARK: - Band

    @ViewBuilder
    private func band(_ layout: ItemTimelineLayout) -> some View {
        if let start = draft.shownStartTime {
            ItemBand(look: look, color: itemColor, times: times(from: start, layout.scale),
                     length: draft.isPlacedSpan ? draft.spanLabel : nil, end: bandEnd(layout),
                     leading: layout.itemLeading) {
                title
            }
        } else if draft.type == .task {
            untimedTaskBand
        } else {
            DialogBand(fill: itemColor, isOutlined: true, leadingInset: ItemTimelineLayout.gutter) {
                Text(draft.isPlacedSpan ? "Add times" : "\(draft.untimedDurationMinutes ?? 0) min")
            } title: {
                title
            }
        }
    }

    /// A timed task's line, dashed.
    private var untimedTaskBand: some View {
        HStack(spacing: 0) {
            Text("Due that day")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(itemColor)
                .padding(.leading, 12)
                .frame(width: DialogMetrics.sideColumnWidth - ItemTimelineLayout.gutter, alignment: .leading)
            title
                .padding(.leading, DialogMetrics.formInset)
                .padding(.trailing, DialogMetrics.trailingInset)
        }
        .frame(height: DialogMetrics.bandHeight)
        .overlay(alignment: .top) {
            DashedLine(color: itemColor)
        }
        .padding(.leading, ItemTimelineLayout.gutter)
    }

    private var title: some View {
        ItemBandTitle(draft: $draft, isDone: isDoneTask, color: itemColor, focus: $focus)
    }

    private var isDoneTask: Bool {
        guard case let .task(_, content)? = editing?.payload else { return false }
        return content.done
    }

    private var look: ItemBandLook {
        switch draft.type {
        case .task: .task
        case .event: .event
        case .cloud: .cloud
        }
    }

    private func times(from start: ClockTime, _ scale: ItemTimelineLayout.Scale) -> [String] {
        guard draft.isPlacedSpan else { return [start.description] }
        guard let end = draft.endTime else { return ["\(start) –"] }
        if draft.endError != nil { return ["Starts \(start)"] }
        guard scale == .days else { return ["\(start) – \(end)"] }
        return ["\(draft.startDate.formatted("EEE")) \(start) –", "\(draft.endDate.formatted("EEE")) \(end)"]
    }

    private func bandEnd(_ layout: ItemTimelineLayout) -> ItemBandEnd {
        // A long item runs just past the bottom edge, so its rounded end isn't seen there.
        if let height = layout.itemHeight { return .lasting(min(height, Self.size.height - Self.bandTop + 40)) }
        guard draft.isPlacedSpan else { return .lasting(DialogMetrics.bandHeight) }
        return draft.endTime == nil ? .open : .impossible
    }

    private func timelineTitle(_ scale: ItemTimelineLayout.Scale) -> String {
        let (start, end) = (draft.startDate, draft.endDate)
        guard scale == .days else { return start.formatted("EEEdMMM") }
        let isOneMonth = start.formatted("MMMy") == end.formatted("MMMy")
        return "\(start.formatted(isOneMonth ? "d" : "dMMM")) – \(end.formatted("dMMM"))"
    }

    // MARK: - Notices

    private var clashingCloud: Block? { draft.clashingCloud(in: blocks) }

    private var shownError: String? {
        error ?? clashingCloud.map(CalendarItemDraft.overlapMessage(with:))
    }

    private func hasNotice(_ layout: ItemTimelineLayout) -> Bool {
        shownError != nil || !layout.unnamedOverlaps.isEmpty
    }

    /// Just under the band: why it can't be saved, or else what it overlaps where the timeline has no room for names.
    @ViewBuilder
    private func notice(_ overlaps: [Block]) -> some View {
        if let shownError {
            DialogProblem(shownError).padding(.top, 12)
        } else if !overlaps.isEmpty {
            HStack(spacing: 12) {
                Text("Overlaps")
                    .foregroundStyle(.secondary)
                    .fixedSize()
                ForEach(overlaps.prefix(3)) { block in
                    HStack(spacing: 6) {
                        Circle().fill(projects.color(of: block)).frame(width: 8, height: 8)
                        Text(block.calendarTitle).lineLimit(1)
                    }
                }
                if overlaps.count > 3 {
                    Text("+\(overlaps.count - 3) more")
                        .foregroundStyle(.secondary)
                        .fixedSize()
                }
            }
            .font(.system(size: 13))
            .padding(.top, 12)
            .padding(.trailing, DialogMetrics.trailingInset)
        }
    }

    // MARK: - Deleting

    private func delete() {
        do {
            try onDelete()
        } catch {
            isConfirmingDelete = false
            self.error = draft.failureMessage(error, verb: "delete")
        }
    }
}

/// Takes the place of the dialog's buttons until it is answered.
private struct DeleteQuestion: View {
    let typeName: String
    let focus: FocusState<ItemDialogFocus?>.Binding
    var onKeep: () -> Void
    var onDelete: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Text("Delete this \(typeName) for good?")
                .font(.system(size: 14))
            Spacer(minLength: 0)
            Button("Keep it", action: onKeep)
                .keyboardShortcut(.cancelAction)
                .buttonStyle(DialogButtonStyle(role: .keep))
                .focusable(false)
                .dialogFocusRing(focus.wrappedValue == .keep)
                .dialogKeyStop(.keep, focus: focus, keys: [.space, .return]) { _ in onKeep() }
            // No default action: holding Return on Delete would answer the question too.
            Button("Delete \(typeName)", action: onDelete)
                .buttonStyle(DialogButtonStyle(role: .confirmDelete))
                .focusable(false)
                .dialogFocusRing(focus.wrappedValue == .confirmDelete)
                .dialogKeyStop(.confirmDelete, focus: focus, keys: [.space, .return]) { _ in onDelete() }
        }
        .padding(.leading, DialogMetrics.formInset)
        .padding(.trailing, 20)
        .frame(height: 64)
        .background(.dangerPanel, in: Rectangle())
    }
}

#Preview {
    let store = try! ProjectStore(database: try! AppDatabase.inMemory())
    try! store.createProject(title: "Thesis", color: .peach, description: "")
    return TimelineItemDialog(projects: store.projects, initialProjectID: store.projects[0].id, type: .event,
                              loadBlocks: { [] }, onCancel: {}, onSave: { _, _ in })
        .frame(width: 900, height: 600)
        .preferredColorScheme(.dark)
}
