//
//  BlockTextField.swift
//  Strata
//

import SwiftUI

/// The editable words of a block — shared by `text`, `header_2` and `todo`,
/// which differ only in how the words are styled.
///
/// Typing goes into a local draft. The draft is saved once typing pauses,
/// and at once when the field loses focus or leaves the screen, so a click
/// elsewhere never strands unsaved words. A pause-based save keeps
/// `updated_at` from moving on every keystroke.
///
/// While the field has focus the draft is the truth and the stored text is
/// not pushed back into it; that would jump the caret mid-sentence.
/// Unfocused, the field follows whatever is stored.
///
/// A text field won't draw a strikethrough, so `isStruckThrough` lays the
/// same words over it as clear `Text` whose only visible ink is the line.
///
/// Shift-Return breaks the line. Return hands the words either side of the
/// caret to `onReturn`, and what happens next — a new block, a change of
/// type — is the list's to decide. (Left to the system, Return would select
/// the whole field, and the next keystroke would replace every word.)
///
/// The arrow keys move the caret out of the field at its edges — up from
/// the top line, down from the bottom one, left from the very start, right
/// from the very end — and Backspace at the very start hands the words to
/// `onBackspaceAtStart`. Each callback returns whether the list did
/// anything; if it didn't, the key does what it normally would.
///
/// A "/" at the start of a word opens the slash menu under the field. The
/// words typed after it filter the menu; ↑/↓ move its highlight, Return
/// chooses, Esc closes it and leaves what was typed. Choosing removes the
/// "/…" and hands the choice, with the words left, to `onSlashCommand`.
/// A space that matches nothing, moving the caret off the command, or
/// leaving the field also closes it. While the field is empty and has the
/// caret, it shows a hint that the menu is there.
struct BlockTextField: View {
    let id: UUID
    /// The text as stored.
    let text: String
    var isStruckThrough = false
    var focus: BlockFocus
    var onSave: (String) -> Void
    var onReturn: (_ head: String, _ tail: String) -> Void
    var onExit: (CaretExit) -> Bool
    /// Backspace with the caret at the very start, with the words as typed.
    var onBackspaceAtStart: (_ text: String) -> Bool
    /// A slash-menu choice, and the block's words with the "/…" removed.
    var onSlashCommand: (SlashCommand, _ remaining: String) -> Void

    @State private var draft: String
    /// What this field last knew to be stored — the stored text, or its own
    /// save — so an unchanged draft is never written again.
    @State private var saved: String
    @State private var selection: TextSelection?
    @State private var pendingSave: Task<Void, Never>?
    @State private var slash: SlashState?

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
            // The whole row is the field, not just its words — a click to
            // the right of a short todo still puts the caret in it.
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
            // The menu hangs just below the field. The list raises the
            // focused row above the rows after it, so they don't cover it.
            // The list draws the menu, over the blocks below this one.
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
                // Arrow keys arrive flagged as function and numeric-pad
                // keys; any real modifier — Shift to select, Option to
                // jump a word — leaves the key to the field.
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
            // The Backspace key arrives as U+007F — the character SwiftUI
            // names `.deleteForward` — rather than as `.delete` (U+0008).
            // Forward delete is a different character (U+F728), so it
            // isn't caught here.
            .onKeyPress(keys: [.delete, KeyEquivalent("\u{7F}")], phases: [.down, .repeat]) { press in
                guard press.modifiers.subtracting([.function, .capsLock]).isEmpty,
                      let editor = FieldEditor.current,
                      FieldEditor.isCaretAtStart(of: editor) else { return .ignored }
                return backspaceAtStart(text: editor.string)
            }
            .onAppear(perform: takeCaretIfAsked)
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
            .onDisappear { saveNow() }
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

    /// The selected range, or an empty range at the caret. With no
    /// selection known, the end of the text.
    private var selectedRange: Range<String.Index> {
        if case let .selection(range)? = selection?.indices {
            return range
        }
        return draft.endIndex..<draft.endIndex
    }

    /// Replaces the selection — or inserts at the caret — with a newline,
    /// and leaves the caret just after it.
    private func insertLineBreak() {
        let range = selectedRange
        let offset = draft.distance(from: draft.startIndex, to: range.lowerBound)
        draft.replaceSubrange(range, with: "\n")
        selection = TextSelection(insertionPoint: draft.index(draft.startIndex, offsetBy: offset + 1))
    }

    /// Keeps the words before the caret, and hands both halves on. Selected
    /// words are dropped, as typing over them would. The draft is cut to
    /// the head first, and counted as saved — the owner writes the head
    /// along with the new block — so nothing writes the old words back.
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

    /// Whether an arrow key takes the caret out of the field it's in.
    ///
    /// Everything is read from the editor — the field that has focus — not
    /// from this field's own state. A held key's repeats keep arriving at
    /// the field that got the first press, even once the caret has moved
    /// on to other blocks, so this field may not be the one with the caret.
    /// The list likewise moves on from whichever block has focus.
    private func arrow(_ key: KeyEquivalent) -> KeyPress.Result {
        guard let editor = FieldEditor.current else { return .ignored }
        let exit: CaretExit
        switch key {
        case .upArrow, .downArrow:
            let isUp = key == .upArrow
            guard isUp ? FieldEditor.isCaretOnFirstLine(of: editor)
                       : FieldEditor.isCaretOnLastLine(of: editor) else { return .ignored }
            let x = FieldEditor.caretRect(in: editor).minX
            exit = isUp ? .up(x: x) : .down(x: x)
        case .leftArrow:
            guard FieldEditor.isCaretAtStart(of: editor) else { return .ignored }
            exit = .left
        case .rightArrow:
            guard FieldEditor.isCaretAtEnd(of: editor) else { return .ignored }
            exit = .right
        default:
            return .ignored
        }
        return onExit(exit) ? .handled : .ignored
    }

    /// Backspace at the start of the field with focus, whose words — as
    /// typed, from its editor — are `text`. Like the arrow keys, it may be
    /// a held key's repeat arriving at a field the caret has since left, so
    /// the list acts on whichever block has focus.
    ///
    /// That block is about to be joined onto another or deleted, so its
    /// words are handed over, and if it's this field, nothing is left to
    /// save.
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

    /// A "/" command being typed: where the "/" is, as a UTF-16 offset
    /// into the words, what follows it up to the caret, and the highlighted
    /// choice.
    private struct SlashState {
        var start: Int
        var query = ""
        var highlighted = SlashCommand.text
    }

    /// Called as "/" is typed, before it lands. Opens the menu only at the
    /// start of a word, so a slash inside one — "and/or", a date — is just
    /// a slash.
    private func openSlashIfWordStart() {
        guard let editor = FieldEditor.current else { return }
        let start = editor.selectedRange().location
        let words = editor.string as NSString
        if start > 0 {
            let before = words.substring(with: NSRange(location: start - 1, length: 1))
            guard before.allSatisfy(\.isWhitespace) else { return }
        }
        slash = SlashState(start: start)
    }

    /// Re-reads the command after each change to the words or the caret,
    /// and closes the menu once there's no command left to read: the "/"
    /// deleted, the caret moved before it or away, words selected, or a
    /// query nothing matches.
    private func updateSlash() {
        guard var state = slash else { return }
        guard isFocused, let editor = FieldEditor.current else {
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

    /// Takes the "/…" out of the words and hands the choice on. As with
    /// Return, the draft is cut first and counted as saved, since the list
    /// writes what's left.
    private func choose(_ command: SlashCommand) {
        guard let state = slash, let editor = FieldEditor.current else { return }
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

    /// Takes focus if the list has asked this field for it, with the caret
    /// where it asked. Runs on appearing as well as on the request changing,
    /// because the block asked for is often one that has only just been
    /// created.
    ///
    /// Focus is taken on the next turn of the run loop. A block that has
    /// just changed type is a new field in the old one's place, and the old
    /// field clears focus as it leaves — after this one has appeared — so
    /// taking it at once would be undone straight away.
    ///
    /// The caret is handed to `FieldEditor` rather than set here. A macOS
    /// text field selects all its words as it takes focus; set afterwards,
    /// the caret would come a frame late, with the whole block flashing
    /// selected in between. `FieldEditor` moves it in the same instant the
    /// select-all happens, before anything is drawn.
    private func takeCaretIfAsked() {
        guard let request = focus.caret.wrappedValue, request.id == id else { return }
        focus.caret.wrappedValue = nil
        let text = draft
        FieldEditor.placeCaretOnFocus(in: text) { editor in
            switch request.place {
            case let .offset(offset):
                let index = text.index(text.startIndex, offsetBy: min(max(offset, 0), text.count))
                return index.utf16Offset(in: text)
            case .end:
                return text.utf16.count
            case let .firstLine(x):
                return FieldEditor.offset(nearX: x, onFirstLine: true, of: editor) ?? 0
            case let .lastLine(x):
                return FieldEditor.offset(nearX: x, onFirstLine: false, of: editor) ?? text.utf16.count
            }
        }
        DispatchQueue.main.async {
            focus.focused.wrappedValue = id
            // Focus that didn't change hands — the field already had it —
            // brings no select-all to hook, so the caret is placed here.
            DispatchQueue.main.async { FieldEditor.placePendingCaret() }
        }
    }
}

/// The list's way of moving focus between blocks: which field has it, and a
/// pending request for a field to take it with the caret at a given place.
/// A click places the caret itself; this is for focus moved by the keyboard
/// or by the list, where nothing else would.
struct BlockFocus {
    var focused: FocusState<UUID?>.Binding
    var caret: Binding<CaretRequest?>
}

/// "Block `id`: take focus, with the caret at `place`."
struct CaretRequest: Equatable {
    enum Place: Equatable {
        /// This many characters in.
        case offset(Int)
        case end
        /// On the first or last line, nearest screen x `x` — where an arrow
        /// key from the block below or above lands.
        case firstLine(x: CGFloat)
        case lastLine(x: CGFloat)
    }

    let id: UUID
    var place = Place.offset(0)
}

/// The caret leaving a field by an arrow key: by line, carrying its screen
/// x so it can land at the same place in the next block; or by character.
enum CaretExit {
    case up(x: CGFloat)
    case down(x: CGFloat)
    case left
    case right
}

