//
//  FocusedFieldCaret.swift
//  Strata
//

import AppKit

/// AppKit's editor exposes the visual line and screen position SwiftUI doesn't;
/// a wrapped paragraph has no newline between its lines, so they cannot be found from the text.
@MainActor
enum FocusedFieldCaret {
    static var current: NSTextView? {
        NSApp.keyWindow?.firstResponder as? NSTextView
    }

    static func caretRect(in view: NSTextView) -> NSRect {
        rect(at: view.selectedRange().location, in: view)
    }

    static func isCaretOnFirstLine(of view: NSTextView) -> Bool {
        abs(caretRect(in: view).midY - rect(at: 0, in: view).midY) < 1
    }

    static func isCaretOnLastLine(of view: NSTextView) -> Bool {
        abs(caretRect(in: view).midY - rect(at: length(of: view), in: view).midY) < 1
    }

    static func isCaretAtStart(of view: NSTextView) -> Bool {
        view.selectedRange() == NSRange(location: 0, length: 0)
    }

    static func isCaretAtEnd(of view: NSTextView) -> Bool {
        view.selectedRange() == NSRange(location: length(of: view), length: 0)
    }

    static func offset(nearX x: CGFloat, onFirstLine: Bool, of view: NSTextView) -> Int? {
        guard let window = view.window else { return nil }
        let line = rect(at: onFirstLine ? 0 : length(of: view), in: view)
        let inWindow = window.convertPoint(fromScreen: NSPoint(x: x, y: line.midY))
        let index = view.characterIndexForInsertion(at: view.convert(inWindow, from: nil))
        return index == NSNotFound ? nil : index
    }

    // MARK: - Placing the caret as focus arrives

    private static var pending: (text: String, offset: (NSTextView) -> Int)?
    private static var observer: NSObjectProtocol?

    /// Taking focus selects all the words; this replaces that selection on the spot so it is never drawn.
    static func placeCaretOnFocus(in text: String, at offset: @escaping (NSTextView) -> Int) {
        pending = (text, offset)
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(
            forName: NSTextView.didChangeSelectionNotification, object: nil, queue: nil
        ) { note in
            // Posted synchronously by the text view on the main thread.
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
