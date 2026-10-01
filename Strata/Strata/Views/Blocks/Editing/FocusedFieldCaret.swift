//
//  FocusedFieldCaret.swift
//  Strata
//

import AppKit

/// The focused text field's editor — the `NSTextView` AppKit lends whichever
/// field has focus — for what SwiftUI doesn't expose: which visual line the
/// caret is on, and where on screen. A wrapped paragraph has several lines
/// and no newline between them, so this can't be worked out from the text.
///
/// Positions are screen x, so a caret can leave one block's field and land
/// at the same horizontal place in another's.
@MainActor
enum FocusedFieldCaret {
    static var current: NSTextView? {
        NSApp.keyWindow?.firstResponder as? NSTextView
    }

    /// Where the caret is, as a screen rect one line tall.
    static func caretRect(in view: NSTextView) -> NSRect {
        rect(at: view.selectedRange().location, in: view)
    }

    static func isCaretOnFirstLine(of view: NSTextView) -> Bool {
        abs(caretRect(in: view).midY - rect(at: 0, in: view).midY) < 1
    }

    static func isCaretOnLastLine(of view: NSTextView) -> Bool {
        abs(caretRect(in: view).midY - rect(at: length(of: view), in: view).midY) < 1
    }

    /// A caret — no words selected — before the first character.
    static func isCaretAtStart(of view: NSTextView) -> Bool {
        view.selectedRange() == NSRange(location: 0, length: 0)
    }

    /// A caret — no words selected — after the last character.
    static func isCaretAtEnd(of view: NSTextView) -> Bool {
        view.selectedRange() == NSRange(location: length(of: view), length: 0)
    }

    /// The UTF-16 offset nearest screen x `x` on the first or last line —
    /// past the line's end means its end, as a click there would.
    static func offset(nearX x: CGFloat, onFirstLine: Bool, of view: NSTextView) -> Int? {
        guard let window = view.window else { return nil }
        let line = rect(at: onFirstLine ? 0 : length(of: view), in: view)
        let inWindow = window.convertPoint(fromScreen: NSPoint(x: x, y: line.midY))
        let index = view.characterIndexForInsertion(at: view.convert(inWindow, from: nil))
        return index == NSNotFound ? nil : index
    }

    // MARK: - Placing the caret as focus arrives

    /// A caret waiting for the field holding `text` to take focus, as a
    /// UTF-16 offset worked out against that field's editor.
    private static var pending: (text: String, offset: (NSTextView) -> Int)?
    private static var observer: NSObjectProtocol?

    /// Puts the caret at `offset` the moment the field holding `text` takes
    /// focus. Taking focus selects all the field's words; this watches for
    /// that selection and replaces it on the spot, so it is never drawn.
    static func placeCaretOnFocus(in text: String, at offset: @escaping (NSTextView) -> Int) {
        pending = (text, offset)
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(
            forName: NSTextView.didChangeSelectionNotification, object: nil, queue: nil
        ) { note in
            // Posted synchronously by the text view, on the main thread —
            // so the view never actually leaves it.
            nonisolated(unsafe) let object = note.object as? NSTextView
            MainActor.assumeIsolated {
                guard let view = object, view === current,
                      let pending, view.string == pending.text,
                      view.selectedRange() == NSRange(location: 0, length: length(of: view)),
                      length(of: view) > 0 else { return }
                place(in: view)
            }
        }
    }

    /// Places a caret still waiting — when focus arrived without the
    /// select-all to hook, or the field was focused already. Also clears
    /// it, so a stale caret can't land on some later click.
    static func placePendingCaret() {
        guard let view = current, let pending, view.string == pending.text else {
            pending = nil
            return
        }
        place(in: view)
    }

    private static func place(in view: NSTextView) {
        guard let offset = pending?.offset(view) else { return }
        pending = nil
        view.setSelectedRange(NSRange(location: min(max(offset, 0), length(of: view)), length: 0))
    }

    private static func length(of view: NSTextView) -> Int {
        (view.string as NSString).length
    }

    private static func rect(at location: Int, in view: NSTextView) -> NSRect {
        view.firstRect(forCharacterRange: NSRange(location: location, length: 0), actualRange: nil)
    }
}

