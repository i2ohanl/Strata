//
//  TimelineItemDialog.swift
//  Strata
//

import SwiftUI

/// A new event, task or cloud, drawn as a band in its place among every project's items that day.
struct TimelineItemDialog: View {
    let projects: [Block]
    let loadBlocks: () -> [Block]
    var onCancel: () -> Void
    var onSave: (_ payload: BlockPayload, _ projectID: UUID) throws -> Void

    @State private var draft: CalendarItemDraft
    @State private var blocks: [Block] = []
    @State private var error: String?
    /// The field whose menu or pop-out is showing.
    @State private var openField: ItemDialogFocus?
    @FocusState private var focus: ItemDialogFocus?

    private static let size = CGSize(width: 800, height: 500)
    private static let bandTop = ItemTimelineLayout.bandTop
    private static let formLeading = DialogMetrics.sideColumnWidth + DialogMetrics.formInset

    init(projects: [Block], initialProjectID: UUID, type: CalendarItemDraft.ItemType = .task,
         loadBlocks: @escaping () -> [Block], onCancel: @escaping () -> Void,
         onSave: @escaping (_ payload: BlockPayload, _ projectID: UUID) throws -> Void) {
        self.projects = projects
        self.loadBlocks = loadBlocks
        self.onCancel = onCancel
        self.onSave = onSave
        _draft = State(initialValue: CalendarItemDraft(type: type, projectID: initialProjectID))
    }

    var body: some View {
        ZStack {
            // Also swallows clicks, so nothing beneath is reachable.
            Color.scrim
                .ignoresSafeArea()

            dialog
        }
        .onAppear { blocks = loadBlocks() }
        .onChange(of: draft) { error = nil }
        .onChange(of: draft.type) {
            if focus != .tabs { focus = .title }
        }
        .dialogFocus($focus, stops: ItemDialogFocus.stops(for: draft), openField: $openField)
    }

    private var dialog: some View {
        let layout = ItemTimelineLayout(blocks: blocks, draft: draft, height: Self.size.height)
        return ZStack(alignment: .topLeading) {
            ItemTimeline(layout: layout, title: timelineTitle(layout.scale),
                         untimed: draft.shownStartTime == nil
                             ? ItemTimelineLayout.untimed(blocks, on: draft.startDate) : nil,
                         clashingID: clashingCloud?.id, color: color(of:))

            topRow
                // Set in by the track's own padding, so the first tab's box lines up with the title.
                .padding(.leading, Self.formLeading - 3)
                .padding(.trailing, DialogMetrics.trailingInset)
                .padding(.top, 27)

            band(layout)
                // A long item hangs below this, rather than stretching the dialog.
                .frame(height: DialogMetrics.bandHeight, alignment: .top)
                .padding(.top, Self.bandTop)

            VStack(alignment: .leading, spacing: 0) {
                notice(layout.unnamedOverlaps)
                form(isLowered: hasNotice(layout))
                    .padding(.trailing, DialogMetrics.trailingInset)
                Spacer(minLength: 0)
                DialogFooter(confirmTitle: "Create \(typeName)", canConfirm: draft.isValid && clashingCloud == nil,
                             // In the notes, Return adds a line.
                             confirmShortcut: focus == .notes
                                 ? KeyboardShortcut(.return, modifiers: .command) : .defaultAction,
                             cancelStop: .cancel, confirmStop: .create, focus: $focus,
                             onCancel: onCancel, onConfirm: create)
                    .padding(.trailing, 20)
                    .padding(.bottom, 18)
            }
            .padding(.leading, Self.formLeading)
            .padding(.top, Self.bandTop + DialogMetrics.bandHeight)
        }
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
        .background(.thickMaterial, in: DialogMetrics.cardShape)
        .clipShape(DialogMetrics.cardShape)
        .shadow(color: .dropShadow, radius: 24, y: 8)
    }

    private var topRow: some View {
        HStack {
            DialogTypeTabs(tabs: CalendarItemDraft.ItemType.allCases, selection: $draft.type, label: \.label,
                           stop: .tabs, focus: $focus)
            Spacer()
            if draft.type == .event {
                DialogSwitch(label: "Timed", isOn: $draft.isTimed, tint: Color(stored: project?.color),
                             stop: .timed, focus: $focus)
            }
        }
    }

    private var typeName: String { draft.type.label.lowercased() }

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
            Line().stroke(itemColor.opacity(.strong), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                .frame(height: 2)
        }
        .padding(.leading, ItemTimelineLayout.gutter)
    }

    private var title: some View {
        HStack(spacing: 12) {
            if draft.type == .task {
                Circle()
                    .strokeBorder(itemColor, lineWidth: 2)
                    .frame(width: 20, height: 20)
                    .accessibilityHidden(true)
            }
            DialogBandTitle(placeholder: "New \(typeName)", text: $draft.title)
                .focused($focus, equals: .title)
        }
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
        error ?? clashingCloud.flatMap {
            BlockStoreError.cloudOverlaps($0.id, title: $0.calendarTitle).errorDescription
        }
    }

    private func hasNotice(_ layout: ItemTimelineLayout) -> Bool {
        shownError != nil || !layout.unnamedOverlaps.isEmpty
    }

    /// Just under the band: why it can't be created, or else what it overlaps where the timeline has no room for names.
    @ViewBuilder
    private func notice(_ overlaps: [Block]) -> some View {
        if let shownError {
            problem(shownError).padding(.top, 12)
        } else if !overlaps.isEmpty {
            HStack(spacing: 12) {
                Text("Overlaps")
                    .foregroundStyle(.secondary)
                    .fixedSize()
                ForEach(overlaps.prefix(3)) { block in
                    HStack(spacing: 6) {
                        Circle().fill(color(of: block)).frame(width: 8, height: 8)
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

    // MARK: - Fields

    private func form(isLowered: Bool) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            whenRow

            HStack(alignment: .top, spacing: 20) {
                DialogMenuField(label: "Project", value: project?.title ?? "", dotColor: Color(stored: project?.color),
                                items: projectItems, stop: .project, focus: $focus, isOpen: isOpen(.project))
                DialogColorField(name: draft.color?.name ?? "Same as \(project?.title ?? "project")", shown: itemColor,
                                 isInherited: draft.color == nil, selection: colorSelection,
                                 stop: .color, focus: $focus, isOpen: isOpen(.color))
            }

            if draft.type != .task {
                textField("Location", prompt: "Add place or link", text: $draft.location, stop: .location)
            }
            // Fewer lines when lowered, so the buttons keep their place.
            notes(lines: isLowered ? 2 : 3)
        }
        .padding(.top, isLowered ? 18 : 24)
    }

    @ViewBuilder
    private var whenRow: some View {
        HStack(alignment: .top, spacing: 20) {
            switch draft.type {
            case .task:
                DialogFormField(label: "Due") {
                    HStack(spacing: 12) {
                        startDateField
                        DialogTimeField(time: $draft.dueTime, placeholder: "Add time",
                                        stop: .startTime, focus: $focus) { draft.shiftDue(byMinutes: $0) }
                    }
                }
            case .event where !draft.isTimed:
                DialogFormField(label: "Day") {
                    startDateField
                }
                lengthField
            case .event, .cloud:
                startField
                endField
            }
        }
    }

    private var startField: some View {
        VStack(alignment: .leading, spacing: 5) {
            DialogFormField(label: "Starts") {
                HStack(spacing: 12) {
                    startDateField
                    DialogTimeField(time: Binding(get: { draft.startTime }, set: setStartTime),
                                    placeholder: "Add time", isWrong: draft.startTime == nil,
                                    stop: .startTime, focus: $focus) { draft.shiftStart(byMinutes: $0) }
                }
            }
            if draft.startTime == nil { problem(draft.endError) }
        }
    }

    /// Always carries the end along, so it is still right after a switch to a timed item.
    private var startDateField: some View {
        dateField(Binding(get: { draft.startDate }, set: { draft.moveStart(date: $0) }), stop: .startDate)
    }

    private func setStartTime(_ time: ClockTime?) {
        if let time { draft.moveStart(time: time) } else { draft.clearStartTime() }
    }

    private var endField: some View {
        VStack(alignment: .leading, spacing: 5) {
            DialogFormField(label: "Ends") {
                HStack(spacing: 12) {
                    dateField($draft.endDate, stop: .endDate)
                    DialogTimeField(time: $draft.endTime, placeholder: "Add time",
                                    isWrong: draft.endTime == nil || (draft.startTime != nil && draft.endError != nil),
                                    stop: .endTime, focus: $focus) {
                        draft.shiftEnd(byMinutes: $0)
                    }
                }
            }
            if draft.startTime != nil { problem(draft.endError) }
        }
    }

    private var lengthField: some View {
        VStack(alignment: .leading, spacing: 5) {
            DialogFormField(label: "Length") {
                HStack(spacing: 4) {
                    TextField("\(CalendarItemDraft.defaultUntimedMinutes)", text: $draft.durationText)
                        .textFieldStyle(.plain)
                        .monospacedDigit()
                        .frame(width: 36)
                        .focused($focus, equals: .length)
                        .dialogFieldFocus(focus == .length)
                        .accessibilityLabel("Length in minutes")
                    Text("min")
                        .foregroundStyle(.secondary)
                }
            }
            problem(draft.durationError)
        }
    }

    private func notes(lines: Int) -> some View {
        textField("Notes", prompt: "Add notes", text: $draft.notes, lines: lines, stop: .notes)
            .onKeyPress(keys: [.return], phases: .down) { press in
                guard press.modifiers.isEmpty, let editor = NSApp.keyWindow?.firstResponder as? NSTextView
                else { return .ignored }
                editor.insertNewlineIgnoringFieldEditor(nil)
                return .handled
            }
    }

    private func textField(_ label: String, prompt: String, text: Binding<String>, lines: Int = 1,
                           stop: ItemDialogFocus) -> some View {
        DialogFormField(label: label) {
            TextField(prompt, text: text, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...lines)
                .focused($focus, equals: stop)
                .dialogFieldFocus(focus == stop)
                .accessibilityLabel(label)
        }
    }

    private func dateField(_ date: Binding<CalendarDate>, stop: ItemDialogFocus) -> some View {
        DialogDateField(date: date, stop: stop, focus: $focus, isOpen: isOpen(stop))
    }

    @ViewBuilder
    private func problem(_ message: String?) -> some View {
        if let message {
            Label(message, systemImage: "exclamationmark.circle")
                .labelIconToTitleSpacing(6)
                .font(.system(size: 13))
                .foregroundStyle(.danger)
                .lineLimit(1)
        }
    }

    private func isOpen(_ field: ItemDialogFocus) -> Binding<Bool> {
        Binding(get: { openField == field }, set: { openField = $0 ? field : nil })
    }

    // MARK: - Project and colour

    private var project: ProjectContent? { projectContent(draft.projectID) }

    private func projectContent(_ id: UUID?) -> ProjectContent? {
        guard case let .project(content)? = projects.first(where: { $0.id == id })?.payload else { return nil }
        return content
    }

    private var projectItems: [PopUpMenu.Item] {
        projects.map { project in
            PopUpMenu.Item(title: projectContent(project.id)?.title ?? "", isSelected: project.id == draft.projectID) {
                draft.projectID = project.id
            }
        }
    }

    private var itemColor: Color { Color(stored: draft.color?.hex ?? project?.color) }

    private func color(of block: Block) -> Color {
        block.displayColor(projectColor: projectContent(block.parentID)?.color)
    }

    /// Picking the project's own colour clears the override, so the item keeps following the project.
    private var colorSelection: Binding<ColorPalette> {
        let inherited = (project?.color).flatMap(ColorPalette.init(hex:)) ?? .defaultSwatch
        return Binding(get: { draft.color ?? inherited }, set: { draft.color = $0 == inherited ? nil : $0 })
    }

    // MARK: - Creating

    private func create() {
        if let problem = ItemDialogFocus.firstProblem(in: draft) {
            focus = problem
            return
        }
        if clashingCloud != nil {
            focus = .startTime
            return
        }
        guard let payload = draft.payload() else { return }
        do {
            try onSave(payload, draft.projectID)
        } catch {
            // A refusal, such as overlapping clouds, reads as a plain statement, not a failure.
            self.error = (error as? BlockStoreError)?.errorDescription
                ?? "Couldn't create \(typeName): \(error.localizedDescription)"
        }
    }
}

/// Space opens a calendar; Up and Down move a day.
private struct DialogDateField<Stop: Hashable>: View {
    @Binding var date: CalendarDate
    let stop: Stop
    let focus: FocusState<Stop?>.Binding
    @Binding var isOpen: Bool

    var body: some View {
        Button { isOpen = true } label: {
            Text(date.formatted("EEEdMMM"))
                .lineLimit(1)
                .fixedSize()
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .accessibilityLabel("Date")
        .accessibilityValue(date.formatted("EEEdMMM"))
        .dialogFieldFocus(focus.wrappedValue == stop || isOpen)
        .dialogKeyStop(stop, focus: focus, keys: [.space, .upArrow, .downArrow]) { key in
            switch key {
            case .upArrow: date = date.adding(days: 1)
            case .downArrow: date = date.adding(days: -1)
            default: isOpen = true
            }
        }
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            DatePicker("", selection: midnightDate, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .padding(12)
        }
    }

    private var midnightDate: Binding<Date> {
        Binding(get: { date.startOfDay() },
                set: { date = CalendarDate($0); isOpen = false })
    }
}

/// Read as it is typed, so a time still being edited is never lost on Create; tidied on leaving the field.
private struct DialogTimeField<Stop: Hashable>: View {
    @Binding var time: ClockTime?
    let placeholder: String
    var isWrong = false
    let stop: Stop
    let focus: FocusState<Stop?>.Binding
    /// Up and Down ask for this many minutes more.
    var onStep: (Int) -> Void

    static var stepMinutes: Int { 15 }

    @State private var text = ""

    private var isFocused: Bool { focus.wrappedValue == stop }

    var body: some View {
        TextField(placeholder, text: $text,
                  prompt: Text(placeholder).foregroundStyle(isWrong ? Color.danger : Color.secondary))
            .textFieldStyle(.plain)
            .foregroundStyle(isWrong ? AnyShapeStyle(.danger) : AnyShapeStyle(.primary))
            .monospacedDigit()
            .frame(width: text.isEmpty ? 66 : 44)
            .focused(focus, equals: stop)
            .dialogFieldFocus(isFocused)
            .onKeyPress(keys: [.upArrow, .downArrow], phases: [.down, .repeat]) { press in
                onStep(press.key == .upArrow ? Self.stepMinutes : -Self.stepMinutes)
                return .handled
            }
            .onAppear { text = time?.description ?? "" }
            .onChange(of: text) {
                if isFocused { readTime() }
            }
            // Text that already reads as this time is left alone, so typing isn't rewritten mid-word.
            .onChange(of: time) { _, new in
                if !isFocused || ClockTime(typed: text) != new { text = new?.description ?? "" }
            }
            .onChange(of: isFocused) { _, focused in
                if !focused { commit() }
            }
    }

    private func commit() {
        readTime()
        text = time?.description ?? ""
    }

    private func readTime() {
        if let typed = ClockTime(typed: text) {
            time = typed
        } else if text.trimmingCharacters(in: .whitespaces).isEmpty {
            time = nil
        }
    }
}

private struct DialogSwitch<Stop: Hashable>: View {
    let label: String
    @Binding var isOn: Bool
    let tint: Color
    let stop: Stop
    let focus: FocusState<Stop?>.Binding

    var body: some View {
        Toggle(label, isOn: $isOn)
            .toggleStyle(.switch)
            .controlSize(.small)
            .tint(tint)
            .font(.system(size: 13))
            .foregroundStyle(.secondary)
            .fixedSize()
            .focusable(false)
            .dialogFieldFocus(focus.wrappedValue == stop)
            .dialogKeyStop(stop, focus: focus, keys: [.space]) { _ in isOn.toggle() }
    }
}

nonisolated private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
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
