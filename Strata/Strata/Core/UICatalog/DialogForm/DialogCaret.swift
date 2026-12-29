//
//  DialogCaret.swift
//  Strata
//

import AppKit

@MainActor
enum DialogCaret {
    /// Return leaves all of a field's text selected, so after a failed save the next key would wipe it.
    /// The selection comes back at no fixed moment, so this looks for it briefly.
    static func moveToEndAfterReturn() {
        Task {
            for _ in 0..<10 {
                if let editor = NSApp.keyWindow?.firstResponder as? NSTextView {
                    let length = (editor.string as NSString).length
                    if length > 0, editor.selectedRange() == NSRange(location: 0, length: length) {
                        editor.setSelectedRange(NSRange(location: length, length: 0))
                    }
                }
                try? await Task.sleep(for: .milliseconds(30))
            }
        }
    }
}
