//
//  BlockTextField.swift
//  Strata
//

import SwiftUI

/// While focused the draft is the truth and stored text isn't pushed back, which would jump the caret; unfocused it follows storage.
/// Saves on a typing pause and when focus leaves, so `updated_at` does not move on every keystroke.
struct BlockTextField: View {
    let id: UUID
    let text: String
    var isStruckThrough = false
    var focus: BlockFocus
    var onSave: (String) -> Void
    var onReturn: (_ head: String, _ tail: String) -> Void
    var onExit: (CaretExit) -> Bool
    var onBackspaceAtStart: (_ text: String) -> Bool
    var onSlashCommand: (SlashCommand, _ remaining: String) -> Void

    @State private var draft: String
    @State private var saved: String
    @State private var selection: TextSelection?
    @State private var pendingSave: Task<Void, Never>?
    @State private var slash: SlashState?
    @Environment(\.textSaveFlusher) private var flusher

    private static let pause: Duration = .milliseconds(500)

    init(id: UUID, text: String, isStruckThrough: Bool = false, focus: BlockFocus,
         onSave: @escaping (String) -> Void,
         onReturn: @escaping (_ head: String, _ tail: String) -> Void,
         onExit: @escaping (CaretExit) -> Bool,
         onBackspaceAtStart: @escaping (_ text: String) -> Bool,
         onSlashCommand: @escaping (SlashCommand, _ remaining: String) -> Void) {
        self.id = id
        self.text = text
        self.isStruckThrough = isStruckThrough
        self.focus = focus
        self.onSave = onSave
        self.onReturn = onReturn
        self.onExit = onExit
        self.onBackspaceAtStart = onBackspaceAtStart
        self.onSlashCommand = onSlashCommand
        _draft = State(initialValue: text)
        _saved = State(initialValue: text)
    }

    private var isFocused: Bool { focus.focused.wrappedValue == id }

    var body: some View {
        TextField("", text: $draft, selection: $selection, axis: .vertical)
            .textFieldStyle(.plain)
            .frame(maxWidth: .infinity, alignment: .leading)
            .focused(focus.focused, equals: id)
            .overlay(alignment: .topLeading) {
                if isStruckThrough {
                    Text(draft)
                        .strikethrough(color: .secondary)
                        .foregroundStyle(.clear)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                } else if isFocused, draft.isEmpty {
                    Text("Type '/' for commands")
                        .foregroundStyle(.tertiary)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            // The list draws the menu over the blocks below, just under this field.
            .anchorPreference(key: SlashMenuPreference.self, value: .bounds) { bounds in
                guard let slash, isFocused else { return nil }
                return SlashMenuRequest(bounds: bounds,
                                        commands: SlashCommand.matching(slash.query),
                                        highlighted: slash.highlighted,
                                        onChoose: choose)
            }
            .onKeyPress(.return, phases: .down) { press in
                if let slash {
                    choose(slash.highlighted)
                } else if press.modifiers == .shift {
                    insertLineBreak()
                } else {
                    splitAtCaret()
                }
                return .handled
            }
            .onKeyPress(keys: [.upArrow, .downArrow, .leftArrow, .rightArrow]) { press in
                // Arrow keys arrive flagged as function and numeric-pad keys;
                // any real modifier (Shift to select, Option to jump a word) leaves the key to the field.
                guard press.modifiers.subtracting([.function, .numericPad, .capsLock]).isEmpty else {
                    return .ignored
                }
                if slash != nil, press.key == .upArrow || press.key == .downArrow {
                    moveHighlight(by: press.key == .upArrow ? -1 : 1)
                    return .handled
                }
                return arrow(press.key)
            }
            .onKeyPress(.escape) {
                guard slash != nil else { return .ignored }
                slash = nil
                return .handled
            }
            .onKeyPress(characters: CharacterSet(charactersIn: "/"), phases: .down) { _ in
                openSlashIfWordStart()
                return .ignored
            }
            // The Backspace key arrives as U+007F, which SwiftUI names `.deleteForward`, not as `.delete`.
            .onKeyPress(keys: [.delete, KeyEquivalent("\u{7F}")], phases: [.down, .repeat]) { press in
                guard press.modifiers.subtracting([.function, .capsLock]).isEmpty,
                      let editor = FocusedFieldCaret.current,
                      FocusedFieldCaret.isCaretAtStart(of: editor) else { return .ignored }
                return backspaceAtStart(text: editor.string)
            }
            .onAppear {
                flusher?.register(id, save: saveNow)
                takeCaretIfAsked()
            }
            .onChange(of: focus.caret.wrappedValue) { takeCaretIfAsked() }
            .onChange(of: draft) {
                scheduleSave()
                updateSlash()
            }
            .onChange(of: selection) { updateSlash() }
            .onChange(of: focus.focused.wrappedValue) { old, new in
                if old == id, new != id {
                    slash = nil
                    saveNow()
                }
            }
            .onChange(of: text) {
                saved = text
                if !isFocused { draft = text }
            }
            .onDisappear {
                saveNow()
                flusher?.unregister(id)
            }
    }

    // MARK: - Saving

    private func scheduleSave() {
        pendingSave?.cancel()
        pendingSave = Task {
            try? await Task.sleep(for: Self.pause)
            guard !Task.isCancelled else { return }
            saveNow()
        }
    }

    private func saveNow() {
        pendingSave?.cancel()
        pendingSave = nil
        if draft != saved {
            saved = draft
            onSave(draft)
        }
    }

    // MARK: - Keys

    private var selectedRange: Range<String.Index> {
        if case let .selection(range)? = selection?.indices {
            return range
        }
        return draft.endIndex..<draft.endIndex
    }

    private func insertLineBreak() {
        let range = selectedRange
        let offset = draft.distance(from: draft.startIndex, to: range.lowerBound)
        draft.replaceSubrange(range, with: "\n")
        selection = TextSelection(insertionPoint: draft.index(draft.startIndex, offsetBy: offset + 1))
    }

    /// The draft is cut to the head and counted as saved, so nothing writes the old words back.
    private func splitAtCaret() {
        let range = selectedRange
        let head = String(draft[..<range.lowerBound])
        let tail = String(draft[range.upperBound...])

        pendingSave?.cancel()
        pendingSave = nil
        draft = head
        saved = head
        onReturn(head, tail)
    }

    /// Reads the focused editor, not this field: a held key's repeats keep arriving at the field that got the first press.
    private func arrow(_ key: KeyEquivalent) -> KeyPress.Result {
        guard let editor = FocusedFieldCaret.current else { return .ignored }
        let exit: CaretExit
        switch key {
        case .upArrow, .downArrow:
            let isUp = key == .upArrow
            guard isUp ? FocusedFieldCaret.isCaretOnFirstLine(of: editor)
                       : FocusedFieldCaret.isCaretOnLastLine(of: editor) else { return .ignored }
            let x = FocusedFieldCaret.caretRect(in: editor).minX
            exit = isUp ? .up(x: x) : .down(x: x)
        case .leftArrow:
            guard FocusedFieldCaret.isCaretAtStart(of: editor) else { return .ignored }
            exit = .left
        case .rightArrow:
            guard FocusedFieldCaret.isCaretAtEnd(of: editor) else { return .ignored }
            exit = .right
        default:
            return .ignored
        }
        return onExit(exit) ? .handled : .ignored
    }

    private func backspaceAtStart(text: String) -> KeyPress.Result {
        guard onBackspaceAtStart(text) else { return .ignored }
        if isFocused {
            pendingSave?.cancel()
            pendingSave = nil
            saved = draft
        }
        return .handled
    }

    // MARK: - Slash menu

    private struct SlashState {
        var start: Int
        var query = ""
        var highlighted = SlashCommand.text
    }

    private func openSlashIfWordStart() {
        guard let editor = FocusedFieldCaret.current else { return }
        let start = editor.selectedRange().location
        let words = editor.string as NSString
        if start > 0 {
            let before = words.substring(with: NSRange(location: start - 1, length: 1))
            guard before.allSatisfy(\.isWhitespace) else { return }
        }
        slash = SlashState(start: start)
    }

    private func updateSlash() {
        guard var state = slash else { return }
        guard isFocused, let editor = FocusedFieldCaret.current else {
            slash = nil
            return
        }
        let words = editor.string as NSString
        let caret = editor.selectedRange()
        guard caret.length == 0, caret.location > state.start, state.start < words.length,
              words.character(at: state.start) == UInt16(UnicodeScalar("/").value) else {
            slash = nil
            return
        }
        state.query = words.substring(with: NSRange(location: state.start + 1,
                                                    length: caret.location - state.start - 1))
        let matches = SlashCommand.matching(state.query)
        guard let first = matches.first else {
            slash = nil
            return
        }
        if !matches.contains(state.highlighted) { state.highlighted = first }
        slash = state
    }

    private func moveHighlight(by step: Int) {
        guard var state = slash else { return }
        let matches = SlashCommand.matching(state.query)
        guard let index = matches.firstIndex(of: state.highlighted) else { return }
        state.highlighted = matches[(index + step + matches.count) % matches.count]
        slash = state
    }

    private func choose(_ command: SlashCommand) {
        guard let state = slash, let editor = FocusedFieldCaret.current else { return }
        let words = editor.string as NSString
        let end = min(max(editor.selectedRange().location, state.start), words.length)
        let remaining = words.replacingCharacters(in: NSRange(location: state.start, length: end - state.start),
                                                  with: "")
        slash = nil
        pendingSave?.cancel()
        pendingSave = nil
        draft = remaining
        saved = remaining
        onSlashCommand(command, remaining)
    }

    // MARK: - Focus

    /// Focus is taken on the next run-loop turn: a block that just changed type is a new field, and the old one clears focus after this appears.
    /// The caret goes through `FocusedFieldCaret` to avoid a frame of everything selected.
    private func takeCaretIfAsked() {
        guard let request = focus.caret.wrappedValue, request.id == id else { return }
        focus.caret.wrappedValue = nil
        let text = draft
        FocusedFieldCaret.placeCaretOnFocus(in: text) { editor in
            switch request.place {
            case let .offset(offset):
                let index = text.index(text.startIndex, offsetBy: min(max(offset, 0), text.count))
                return index.utf16Offset(in: text)
            case .end:
                return text.utf16.count
            case let .firstLine(x):
                return FocusedFieldCaret.offset(nearX: x, onFirstLine: true, of: editor) ?? 0
            case let .lastLine(x):
                return FocusedFieldCaret.offset(nearX: x, onFirstLine: false, of: editor) ?? text.utf16.count
            }
        }
        DispatchQueue.main.async {
            focus.focused.wrappedValue = id
            // Focus didn't change hands, so there is no select-all to hook; place the caret here.
            DispatchQueue.main.async { FocusedFieldCaret.placePendingCaret() }
        }
    }
}
