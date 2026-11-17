//
//  CalendarItemDialog.swift
//  Strata
//

import SwiftUI

/// Knows nothing of the page it was opened from: it is handed projects and a way to read their blocks,
/// and hands back the block to save and the project to put it in.
struct CalendarItemDialog: View {
    let projects: [Block]
    let calendarBlocks: (_ projectID: UUID) -> [Block]
    var onCancel: () -> Void
    var onSave: (_ payload: BlockPayload, _ projectID: UUID) throws -> Void
    let editing: Block?
    var onDelete: () throws -> Void

    @State private var draft: CalendarItemDraft
    @State private var projectBlocks: [Block] = []
    @State private var error: String?
    @State private var isConfirmingDelete = false
    @FocusState private var isTitleFocused: Bool
    @FocusState private var isNotesFocused: Bool
    @FocusState private var isLocationFocused: Bool
    @FocusState private var isDurationFocused: Bool

    /// Every type uses the tallest height, so switching tabs never moves the tab bar or the buttons.
    private static let fieldsHeight: CGFloat = 300
    private static let formWidth: CGFloat = 520
    private static let previewWidth: CGFloat = 260

    init(projects: [Block], initialProjectID: UUID, type: CalendarItemDraft.ItemType = .task,
         editing: Block? = nil,
         calendarBlocks: @escaping (_ projectID: UUID) -> [Block],
         onCancel: @escaping () -> Void,
         onSave: @escaping (_ payload: BlockPayload, _ projectID: UUID) throws -> Void,
         onDelete: @escaping () throws -> Void = {}) {
        self.projects = projects
        self.editing = editing
        self.calendarBlocks = calendarBlocks
        self.onCancel = onCancel
        self.onSave = onSave
        self.onDelete = onDelete
        _draft = State(initialValue: editing.flatMap { CalendarItemDraft(editing: $0) }
            ?? CalendarItemDraft(type: type, projectID: initialProjectID))
    }

    private func shownBlocks(_ projectID: UUID) -> [Block] {
        calendarBlocks(projectID).filter { $0.id != editing?.id }
    }

    var body: some View {
        ZStack {
            // Also swallows clicks, so nothing beneath is reachable.
            Color.scrim
                .ignoresSafeArea()

            dialog
        }
        .onAppear {
            isTitleFocused = true
            projectBlocks = shownBlocks(draft.projectID)
        }
        .onChange(of: draft.projectID) { _, projectID in
            projectBlocks = shownBlocks(projectID)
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
            ItemTypeBar(selection: $draft.type, accent: accent,
                        types: editing == nil ? CalendarItemDraft.ItemType.allCases : [draft.type])

            VStack(alignment: .leading, spacing: 14) {
                titleRow
                fields
                    .frame(height: Self.fieldsHeight, alignment: .top)
            }

            footer
        }
        .padding(20)
        .frame(width: Self.formWidth)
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

            row("Project") {
                ProjectMenuField(projects: projects, selection: $draft.projectID)
                    .disabled(editing != nil)
            }
            row("Notes") {
                TextField("Add notes…", text: $draft.notes, axis: .vertical)
                    .lineLimit(3...3)
                    .focused($isNotesFocused)
                    .dialogField(focused: isNotesFocused)
            }
        }
    }

    private func row<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(alignment: .top, spacing: 8) {
            ItemFieldLabel(label)
            // Fills the rest of the row, so wide fields end at the same right edge as the tabs and title row.
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var taskRows: some View {
        row("Due") {
            HStack(spacing: 8) {
                CalendarDateField(date: $draft.startDate)
                ClockTimeField(time: $draft.dueTime, placeholder: "Time", isOptional: true)
                Text("optional")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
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
                CalendarDateField(date: $draft.startDate)
            }
            row("Duration") {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        TextField("\(CalendarItemDraft.defaultUntimedMinutes)", text: $draft.durationText)
                            .focused($isDurationFocused)
                            .dialogField(focused: isDurationFocused)
                            .frame(width: 72)
                        Text("min")
                            .foregroundStyle(.secondary)
                        Text("optional")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    problem(draft.durationError)
                }
            }
            row("Location") { locationField }
        }
    }

    @ViewBuilder
    private var spanRows: some View {
        row("Starts") {
            HStack(spacing: 8) {
                CalendarDateField(date: Binding(get: { draft.startDate },
                                                set: { draft.moveStart(date: $0) }))
                ClockTimeField(time: Binding(get: { draft.startTime },
                                             set: { if let new = $0 { draft.moveStart(time: new) } }))
            }
        }
        row("Ends") {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    CalendarDateField(date: $draft.endDate)
                    ClockTimeField(time: Binding(get: { draft.endTime },
                                                 set: { if let new = $0 { draft.endTime = new } }))
                    if let span = draft.spanLabel {
                        Text(span)
                            .foregroundStyle(.secondary)
                    }
                }
                problem(draft.endError)
            }
        }
        row("Location") { locationField }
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

#Preview {
    let store = try! ProjectStore(database: try! AppDatabase.inMemory())
    try! store.createProject(title: "Thesis", color: .peach, description: "")
    try! store.createProject(title: "Gym plan", color: .celery, description: "")
    return CalendarItemDialog(projects: store.projects, initialProjectID: store.projects[0].id,
                              calendarBlocks: { _ in [] }, onCancel: {}, onSave: { _, _ in })
        .frame(width: 800, height: 600)
}
