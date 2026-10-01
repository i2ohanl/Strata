//
//  TextSaveFlusher.swift
//  Strata
//

import Foundation

/// A way for a page to make every block field write its unsaved words
/// *now*. A field normally saves when typing pauses, so the last few
/// keystrokes can still be waiting; an undo has to see them stored — and
/// journaled — before it reverses anything.
///
/// Fields register as they appear and unregister as they go. Flushing is
/// synchronous: when `flush()` returns, every field has saved.
final class TextSaveFlusher {
    private var saves: [UUID: () -> Void] = [:]

    func register(_ id: UUID, save: @escaping () -> Void) {
        saves[id] = save
    }

    func unregister(_ id: UUID) {
        saves[id] = nil
    }

    /// Runs every field's save. A field with nothing unsaved does nothing.
    func flush() {
        for save in saves.values { save() }
    }
}
