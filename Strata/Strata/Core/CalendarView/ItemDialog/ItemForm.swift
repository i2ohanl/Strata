//
//  ItemForm.swift
//  Strata
//

import SwiftUI

/// The fields under the band, the same in the item dialog and the month's popover.
struct ItemForm: View {
    struct Metrics {
        let columnSpacing: CGFloat
        let rowSpacing: CGFloat
        let dateTimeSpacing: CGFloat

        static let dialog = Metrics(columnSpacing: 20, rowSpacing: 18, dateTimeSpacing: 12)
        static let popover = Metrics(columnSpacing: 14, rowSpacing: 16, dateTimeSpacing: 8)
    }

    @Binding var draft: CalendarItemDraft
    let projects: ItemProjects
    var isEditing = false
    let metrics: Metrics
    let notesLines: Int
    let focus: FocusState<ItemDialogFocus?>.Binding
    /// The field whose menu or pop-out is showing.
    @Binding var openField: ItemDialogFocus?

    var body: some View {
        VStack(alignment: .leading, spacing: metrics.rowSpacing) {
            whenRow

            HStack(alignment: .top, spacing: metrics.columnSpacing) {
                projectField
                DialogColorField(name: draft.colorName(projectTitle: project?.title ?? "project"),
                                 shown: projects.color(of: draft),
                                 isInherited: draft.colorHex == nil, marksSelection: shownPaletteColor != nil,
                                 selection: colorSelection,
                                 stop: .color, focus: focus, isOpen: isOpen(.color))
            }

            if draft.type != .task {
                textField("Location", prompt: "Add place or link", text: $draft.location, stop: .location)
            }
            notes(lines: notesLines)
        }
    }

    private var project: ProjectContent? { projects.content(of: draft.projectID) }

    private func isOpen(_ field: ItemDialogFocus) -> Binding<Bool> {
        Binding(get: { openField == field }, set: { openField = $0 ? field : nil })
    }

    // MARK: - Project and colour

    @ViewBuilder
    private var projectField: some View {
        let dotColor = Color(stored: project?.color)
        if !isEditing {
            DialogMenuField(label: "Project", value: project?.title ?? "", dotColor: dotColor,
                            items: projectItems, stop: .project, focus: focus, isOpen: isOpen(.project))
        } else {
            DialogFormField(label: "Project") {
                DialogMenuValue(text: project?.title ?? "", dotColor: dotColor, isFixed: true)
            }
        }
    }

    private var projectItems: [PopUpMenu.Item] {
        projects.blocks.map { block in
            PopUpMenu.Item(title: projects.content(of: block.id)?.title ?? "", isSelected: block.id == draft.projectID) {
                draft.projectID = block.id
            }
        }
    }

    private var projectPaletteColor: ColorPalette? { (project?.color).flatMap(ColorPalette.init(hex:)) }

    /// `nil` when the item is drawn in a colour that isn't in the palette.
    private var shownPaletteColor: ColorPalette? { draft.colorHex == nil ? projectPaletteColor : draft.color }

    /// Picking the project's own colour clears the override, so the item keeps following the project.
    private var colorSelection: Binding<ColorPalette> {
        Binding(get: { shownPaletteColor ?? .defaultSwatch },
                set: { draft.color = $0 == projectPaletteColor ? nil : $0 })
    }

    // MARK: - When

    @ViewBuilder
    private var whenRow: some View {
        HStack(alignment: .top, spacing: metrics.columnSpacing) {
            switch draft.type {
            case .task:
                DialogFormField(label: "Due") {
                    HStack(spacing: metrics.dateTimeSpacing) {
                        startDateField
                        DialogTimeField(time: $draft.dueTime, placeholder: "Add time",
                                        stop: .startTime, focus: focus) { draft.shiftDue(byMinutes: $0) }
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
        column {
            DialogFormField(label: "Starts") {
                HStack(spacing: metrics.dateTimeSpacing) {
                    startDateField
                    DialogTimeField(time: Binding(get: { draft.startTime }, set: setStartTime),
                                    placeholder: "Add time", isWrong: draft.startTime == nil,
                                    stop: .startTime, focus: focus) { draft.shiftStart(byMinutes: $0) }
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
        column {
            DialogFormField(label: "Ends") {
                HStack(spacing: metrics.dateTimeSpacing) {
                    dateField($draft.endDate, stop: .endDate)
                    DialogTimeField(time: $draft.endTime, placeholder: "Add time",
                                    isWrong: draft.endTime == nil || (draft.startTime != nil && draft.endError != nil),
                                    stop: .endTime, focus: focus) {
                        draft.shiftEnd(byMinutes: $0)
                    }
                }
            }
            if draft.startTime != nil { problem(draft.endError) }
        }
    }

    private var lengthField: some View {
        column {
            DialogFormField(label: "Length") {
                HStack(spacing: 4) {
                    TextField("\(CalendarItemDraft.defaultUntimedMinutes)", text: $draft.durationText)
                        .textFieldStyle(.plain)
                        .monospacedDigit()
                        .frame(width: 36)
                        .focused(focus, equals: .length)
                        .dialogFieldFocus(focus.wrappedValue == .length)
                        .accessibilityLabel("Length in minutes")
                    Text("min")
                        .foregroundStyle(.secondary)
                }
            }
            problem(draft.durationError)
        }
    }

    /// Half the row, even where a message runs past it.
    private func column(@ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 5, content: content)
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
    }

    private func problem(_ message: String?) -> some View {
        DialogProblem(message).fixedSize()
    }

    private func dateField(_ date: Binding<CalendarDate>, stop: ItemDialogFocus) -> some View {
        DialogDateField(date: date, stop: stop, focus: focus, isOpen: isOpen(stop))
    }

    // MARK: - Location and notes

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
                .focused(focus, equals: stop)
                .dialogFieldFocus(focus.wrappedValue == stop)
                .accessibilityLabel(label)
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
            DatePopOut(date: date) { picked in
                if let picked { date = picked }
                isOpen = false
            }
        }
    }
}

/// The arrows move by a day or a week, Return or Space picks, and Escape closes.
/// The system calendar's own keys are off: they leave Return to the dialog's Create button.
private struct DatePopOut: View {
    var onClose: (_ picked: CalendarDate?) -> Void

    @State private var highlighted: CalendarDate
    @FocusState private var isFocused: Bool

    init(date: CalendarDate, onClose: @escaping (_ picked: CalendarDate?) -> Void) {
        self.onClose = onClose
        _highlighted = State(initialValue: date)
    }

    var body: some View {
        DatePicker("", selection: Binding(get: { highlighted.startOfDay() }, set: { onClose(CalendarDate($0)) }),
                   displayedComponents: .date)
            .datePickerStyle(.graphical)
            .labelsHidden()
            .focusable(false)
            .padding(12)
            .focusable()
            .focused($isFocused)
            .focusEffectDisabled()
            .onKeyPress(phases: [.down, .repeat], action: handleKey)
            .onAppear { isFocused = true }
    }

    private func handleKey(_ press: KeyPress) -> KeyPress.Result {
        switch press.key {
        case .leftArrow: highlighted = highlighted.adding(days: -1)
        case .rightArrow: highlighted = highlighted.adding(days: 1)
        case .upArrow: highlighted = highlighted.adding(days: -7)
        case .downArrow: highlighted = highlighted.adding(days: 7)
        case .return, .space: onClose(highlighted)
        case .escape: onClose(nil)
        default: return .ignored
        }
        return .handled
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
