//
//  CalendarItemDialog.swift
//  Strata
//

import SwiftUI

/// The month view's popover for a new item; the popover itself is the card.
struct CalendarItemDialog: View {
    let projects: [Block]
    var onCancel: () -> Void
    var onSave: (_ payload: BlockPayload, _ projectID: UUID) throws -> Void
    var onDraftChange: (CalendarItemDraft) -> Void

    @State private var draft: CalendarItemDraft
    @State private var error: String?
    @FocusState private var isTitleFocused: Bool
    @FocusState private var isNotesFocused: Bool
    @FocusState private var isLocationFocused: Bool
    @FocusState private var isDurationFocused: Bool

    /// Every type uses the tallest height, so switching tabs never moves the tab bar or the buttons.
    private static let fieldsHeight: CGFloat = 286
    private static let formWidth: CGFloat = 340

    init(projects: [Block], initialProjectID: UUID, type: CalendarItemDraft.ItemType = .task,
         day: CalendarDate? = nil, through lastDay: CalendarDate? = nil, blankTimes: Bool = false,
         onCancel: @escaping () -> Void,
         onSave: @escaping (_ payload: BlockPayload, _ projectID: UUID) throws -> Void,
         onDraftChange: @escaping (CalendarItemDraft) -> Void = { _ in }) {
        self.projects = projects
        self.onCancel = onCancel
        self.onSave = onSave
        self.onDraftChange = onDraftChange
        _draft = State(initialValue: CalendarItemDraft(type: type, projectID: initialProjectID, on: day,
                                                       through: lastDay, blankTimes: blankTimes))
    }

    var body: some View {
        form
            .onAppear { isTitleFocused = true }
            .onChange(of: draft, initial: true) { _, draft in
                onDraftChange(draft)
            }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 18) {
            DialogTabBar(tabs: CalendarItemDraft.ItemType.allCases,
                         selection: $draft.type, accent: accent, label: \.label)

            VStack(alignment: .leading, spacing: 14) {
                titleRow
                fields
                    .frame(height: Self.fieldsHeight, alignment: .top)
            }

            footer
        }
        .padding(16)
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

                ColorCircleButton(shown: Color(stored: draft.colorHex ?? projectColor),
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

    /// Picking the project's own colour clears the override, so the item keeps following the project.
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

            ProjectMenuField(projects: projects, selection: $draft.projectID, width: nil)
            TextField("Add notes…", text: $draft.notes, axis: .vertical)
                .lineLimit(2...2)
                .focused($isNotesFocused)
                .dialogField(focused: isNotesFocused)
        }
    }

    /// The note after a time ("optional", "1h") gets a slot of its own, so the times line up.
    private static let timeNoteWidth: CGFloat = 40

    private func row<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(alignment: .top, spacing: 8) {
            ItemFieldLabel(label, width: 56)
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
                CalendarDateField(date: $draft.startDate)
            }
            row("Duration") {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        TextField("\(CalendarItemDraft.defaultUntimedMinutes)", text: $draft.durationText)
                            .focused($isDurationFocused)
                            .dialogField(focused: isDurationFocused)
                        Text("min")
                            .foregroundStyle(.secondary)
                        Text("optional")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    problem(draft.durationError)
                }
            }
            locationField
        }
    }

    @ViewBuilder
    private var spanRows: some View {
        row("Starts") {
            HStack(spacing: 8) {
                CalendarDateField(date: Binding(get: { draft.startDate },
                                                set: { draft.moveStart(date: $0) }))
                ClockTimeField(time: Binding(get: { draft.startTime },
                                             set: { new in
                                                 if let new { draft.moveStart(time: new) } else { draft.startTime = nil }
                                             }),
                               isOptional: draft.allowsBlankTimes)
                timeNote(EmptyView())
            }
        }
        row("Ends") {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    CalendarDateField(date: $draft.endDate)
                    ClockTimeField(time: $draft.endTime, isOptional: draft.allowsBlankTimes)
                    timeNote(Text(draft.spanLabel ?? "").foregroundStyle(.secondary))
                }
                problem(draft.endError)
            }
        }
        locationField
    }

    private func timeNote(_ note: some View) -> some View {
        note.fixedSize()
            .frame(width: Self.timeNoteWidth, height: 31, alignment: .leading)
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
            Button("Create \(draft.type.label.lowercased())", action: save)
                .keyboardShortcut(.defaultAction)
                .buttonStyle(HoverButtonStyle(prominent: true, fill: accent))
                .disabled(!draft.isValid)
        }
    }

    private func save() {
        guard let payload = draft.payload() else { return }
        do {
            try onSave(payload, draft.projectID)
        } catch let error as BlockStoreError {
            // A refusal reads as a plain statement, not a failure.
            self.error = error.errorDescription
                ?? "Couldn't create \(draft.type.label.lowercased()): \(error.localizedDescription)"
        } catch {
            self.error = "Couldn't create \(draft.type.label.lowercased()): \(error.localizedDescription)"
        }
    }
}

#Preview {
    let store = try! ProjectStore(database: try! AppDatabase.inMemory())
    try! store.createProject(title: "Run Club", color: .coral, description: "")
    return CalendarItemDialog(projects: store.projects, initialProjectID: store.projects[0].id, type: .event,
                              day: CalendarDate("2026-12-07")!, onCancel: {}, onSave: { _, _ in })
}
