//
//  CalendarItemDialog.swift
//  Strata
//

import SwiftUI

/// Knows nothing of the page it was opened from: it is handed projects and a way to read their blocks,
/// and hands back the block to save and the project to put it in.
struct CalendarItemDialog: View {
    enum Presentation {
        /// Over a scrim, with the calendar preview beside the form.
        case centered
        /// Inside a popover pointing at a day, so the popover is the card and there is no preview.
        case anchored
    }

    let projects: [Block]
    let calendarBlocks: (_ projectID: UUID) -> [Block]
    var onCancel: () -> Void
    var onSave: (_ payload: BlockPayload, _ projectID: UUID) throws -> Void
    let editing: Block?
    var onDelete: () throws -> Void
    let presentation: Presentation
    var onDraftChange: (CalendarItemDraft) -> Void

    @State private var draft: CalendarItemDraft
    @State private var projectBlocks: [Block] = []
    @State private var error: String?
    @State private var isConfirmingDelete = false
    @FocusState private var isTitleFocused: Bool
    @FocusState private var isNotesFocused: Bool
    @FocusState private var isLocationFocused: Bool
    @FocusState private var isDurationFocused: Bool

    /// Every type uses the tallest height, so switching tabs never moves the tab bar or the buttons.
    private var fieldsHeight: CGFloat { presentation == .centered ? 300 : 286 }
    private var formWidth: CGFloat { presentation == .centered ? 520 : 340 }
    private static let previewWidth: CGFloat = 260

    init(projects: [Block], initialProjectID: UUID, type: CalendarItemDraft.ItemType = .task,
         day: CalendarDate? = nil, through lastDay: CalendarDate? = nil, blankTimes: Bool = false,
         editing: Block? = nil, presentation: Presentation = .centered,
         calendarBlocks: @escaping (_ projectID: UUID) -> [Block],
         onCancel: @escaping () -> Void,
         onSave: @escaping (_ payload: BlockPayload, _ projectID: UUID) throws -> Void,
         onDelete: @escaping () throws -> Void = {},
         onDraftChange: @escaping (CalendarItemDraft) -> Void = { _ in }) {
        self.projects = projects
        self.editing = editing
        self.calendarBlocks = calendarBlocks
        self.onCancel = onCancel
        self.onSave = onSave
        self.onDelete = onDelete
        self.presentation = presentation
        self.onDraftChange = onDraftChange
        _draft = State(initialValue: editing.flatMap { CalendarItemDraft(editing: $0) }
            ?? CalendarItemDraft(type: type, projectID: initialProjectID, on: day, through: lastDay,
                                 blankTimes: blankTimes))
    }

    private func shownBlocks(_ projectID: UUID) -> [Block] {
        calendarBlocks(projectID).filter { $0.id != editing?.id }
    }

    var body: some View {
        content
            .onAppear {
                isTitleFocused = true
                projectBlocks = shownBlocks(draft.projectID)
            }
            .onChange(of: draft.projectID) { _, projectID in
                projectBlocks = shownBlocks(projectID)
            }
            .onChange(of: draft, initial: true) { _, draft in
                onDraftChange(draft)
            }
    }

    @ViewBuilder
    private var content: some View {
        switch presentation {
        case .centered:
            ZStack {
                // Also swallows clicks, so nothing beneath is reachable.
                Color.scrim
                    .ignoresSafeArea()

                dialog
            }
        case .anchored:
            form
        }
    }

    /// The preview sits in a strip kept free beside the form, so it matches the form's height without making it taller.
    private var dialog: some View {
        form
            .padding(.trailing, Self.previewWidth)
            .overlay(alignment: .trailing) {
                HStack(spacing: 0) {
                    Divider()
                    CalendarPreview(blocks: projectBlocks, project: chosenProjectContent, draft: draft)
                        .frame(width: Self.previewWidth - 1)
                        .background(.insetPanel)
                }
            }
            .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 12))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: .dropShadow, radius: 24, y: 8)
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 18) {
            // An item being edited keeps its type, so only that one is shown.
            DialogTabBar(tabs: editing == nil ? CalendarItemDraft.ItemType.allCases : [draft.type],
                         selection: $draft.type, accent: accent, label: \.label)

            VStack(alignment: .leading, spacing: 14) {
                titleRow
                fields
                    .frame(height: fieldsHeight, alignment: .top)
            }

            footer
        }
        .padding(presentation == .centered ? 20 : 16)
        .frame(width: formWidth)
    }

    // MARK: - Title and colour

    private var titleRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Title")
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                TextField("", text: $draft.title)
                    .font(.title3.weight(.semibold))
                    .focused($isTitleFocused)
                    .dialogField(focused: isTitleFocused)

                ColorCircleButton(shown: Color(stored: draft.color?.hex ?? projectColor),
                                  selection: colorSelection)
            }
        }
    }

    private var accent: Color {
        Color(stored: projectColor)
    }

    private var chosenProject: Block? {
        projects.first { $0.id == draft.projectID }
    }

    private var chosenProjectContent: ProjectContent? {
        guard case let .project(content)? = chosenProject?.payload else { return nil }
        return content
    }

    private var projectColor: String? {
        chosenProjectContent?.color
    }

    /// Picking the project's own colour clears the override, so the item keeps following the project (§4).
    private var colorSelection: Binding<ColorPalette> {
        let inherited = projectColor.flatMap(ColorPalette.init(hex:)) ?? .defaultSwatch
        return Binding(
            get: { draft.color ?? inherited },
            set: { draft.color = $0 == inherited ? nil : $0 })
    }

    // MARK: - Fields

    private var fields: some View {
        VStack(alignment: .leading, spacing: 12) {
            switch draft.type {
            case .task: taskRows
            case .event: eventRows
            case .cloud: spanRows
            }

            Divider()

            promptedRow("Project") {
                ProjectMenuField(projects: projects, selection: $draft.projectID,
                                 width: presentation == .centered ? 200 : nil)
                    .disabled(editing != nil)
            }
            promptedRow("Notes") {
                TextField("Add notes…", text: $draft.notes, axis: .vertical)
                    .lineLimit(presentation == .centered ? 3...3 : 2...2)
                    .focused($isNotesFocused)
                    .dialogField(focused: isNotesFocused)
            }
        }
    }

    private var isCentered: Bool { presentation == .centered }
    private var dateWidth: CGFloat? { isCentered ? 132 : nil }
    /// In the popover, the note after a time ("optional", "1h") gets a slot of its own, so the times line up.
    private static let anchoredNoteWidth: CGFloat = 40

    private func row<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(alignment: .top, spacing: 8) {
            ItemFieldLabel(label, width: isCentered ? 84 : 56)
            // Fills the rest of the row, so wide fields end at the same right edge as the tabs and title row.
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// For a field whose placeholder already says what it is: the popover drops the label to stay compact.
    @ViewBuilder
    private func promptedRow<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        switch presentation {
        case .centered: row(label, content: content)
        case .anchored: content().frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var taskRows: some View {
        row("Due") {
            HStack(spacing: 8) {
                CalendarDateField(date: $draft.startDate, width: dateWidth)
                ClockTimeField(time: $draft.dueTime, placeholder: "Time", isOptional: true)
                timeNote(Text("optional").font(.caption).foregroundStyle(.tertiary))
            }
        }
    }

    @ViewBuilder
    private var eventRows: some View {
        row("Timed") {
            Toggle("Timed", isOn: $draft.isTimed)
                .toggleStyle(.switch)
                .tint(accent)
                .labelsHidden()
                .frame(height: 31)
        }

        if draft.isTimed {
            spanRows
        } else {
            row("Date") {
                CalendarDateField(date: $draft.startDate, width: dateWidth)
            }
            row("Duration") {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        TextField("\(CalendarItemDraft.defaultUntimedMinutes)", text: $draft.durationText)
                            .focused($isDurationFocused)
                            .dialogField(focused: isDurationFocused)
                            .frame(width: isCentered ? 72 : nil)
                        Text("min")
                            .foregroundStyle(.secondary)
                        Text("optional")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    problem(draft.durationError)
                }
            }
            promptedRow("Location") { locationField }
        }
    }

    @ViewBuilder
    private var spanRows: some View {
        row("Starts") {
            HStack(spacing: 8) {
                CalendarDateField(date: Binding(get: { draft.startDate },
                                                set: { draft.moveStart(date: $0) }),
                                  width: dateWidth)
                ClockTimeField(time: Binding(get: { draft.startTime },
                                             set: { new in
                                                 if let new { draft.moveStart(time: new) } else { draft.startTime = nil }
                                             }),
                               isOptional: draft.allowsBlankTimes)
                if !isCentered { timeNote(EmptyView()) }
            }
        }
        row("Ends") {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    CalendarDateField(date: $draft.endDate, width: dateWidth)
                    ClockTimeField(time: $draft.endTime, isOptional: draft.allowsBlankTimes)
                    if let span = draft.spanLabel {
                        timeNote(Text(span).foregroundStyle(.secondary))
                    } else if !isCentered {
                        timeNote(EmptyView())
                    }
                }
                problem(draft.endError)
            }
        }
        promptedRow("Location") { locationField }
    }

    @ViewBuilder
    private func timeNote(_ note: some View) -> some View {
        if isCentered {
            note
        } else {
            note.fixedSize()
                .frame(width: Self.anchoredNoteWidth, height: 31, alignment: .leading)
        }
    }

    private var locationField: some View {
        TextField("Add location or call link", text: $draft.location)
            .focused($isLocationFocused)
            .dialogField(focused: isLocationFocused)
    }

    @ViewBuilder
    private func problem(_ message: String?) -> some View {
        if let message {
            Text(message)
                .font(.caption)
                .foregroundStyle(.danger)
        }
    }

    // MARK: - Footer

    private var footer: some View {
        HStack {
            if editing != nil {
                Button("Delete") { isConfirmingDelete = true }
                    .buttonStyle(HoverButtonStyle(prominent: true, fill: .danger))
            }
            if let error {
                Text(error)
                    .font(.callout)
                    .foregroundStyle(.danger)
                    .lineLimit(2)
            }
            Spacer()
            Button("Cancel", action: onCancel)
                .keyboardShortcut(.cancelAction)
                .buttonStyle(HoverButtonStyle())
            Button(editing == nil ? "Create \(draft.type.label.lowercased())" : "Save", action: save)
                .keyboardShortcut(.defaultAction)
                .buttonStyle(HoverButtonStyle(prominent: true, fill: accent))
                .disabled(!draft.isValid)
        }
        .alert("Delete “\(draft.title)”?", isPresented: $isConfirmingDelete) {
            Button("Delete \(draft.type.label)", role: .destructive, action: delete)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This \(draft.type.label.lowercased()) will be deleted for good.")
        }
    }

    private func save() {
        guard let payload = draft.payload(projectColor: projectColor) else { return }
        let verb = editing == nil ? "create" : "save"
        do {
            try onSave(payload, draft.projectID)
        } catch let error as BlockStoreError {
            // A refusal reads as a plain statement, not a failure.
            self.error = error.errorDescription
                ?? "Couldn't \(verb) \(draft.type.label.lowercased()): \(error.localizedDescription)"
        } catch {
            self.error = "Couldn't \(verb) \(draft.type.label.lowercased()): \(error.localizedDescription)"
        }
    }

    private func delete() {
        do {
            try onDelete()
        } catch {
            self.error = "Couldn't delete \(draft.type.label.lowercased()): \(error.localizedDescription)"
        }
    }
}

#Preview("Centered") {
    let store = try! ProjectStore(database: try! AppDatabase.inMemory())
    try! store.createProject(title: "Thesis", color: .peach, description: "")
    try! store.createProject(title: "Gym plan", color: .celery, description: "")
    return CalendarItemDialog(projects: store.projects, initialProjectID: store.projects[0].id,
                              calendarBlocks: { _ in [] }, onCancel: {}, onSave: { _, _ in })
        .frame(width: 800, height: 600)
}

#Preview("Anchored") {
    let store = try! ProjectStore(database: try! AppDatabase.inMemory())
    try! store.createProject(title: "Run Club", color: .coral, description: "")
    return CalendarItemDialog(projects: store.projects, initialProjectID: store.projects[0].id, type: .event,
                              day: CalendarDate("2026-12-07")!, presentation: .anchored,
                              calendarBlocks: { _ in [] }, onCancel: {}, onSave: { _, _ in })
}
