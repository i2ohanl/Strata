//
//  TextSaveFlusher.swift
//  Strata
//

import Foundation

/// Lets an undo see typing still waiting on the pause stored and journaled first. `flush()` is synchronous.
final class TextSaveFlusher {
    private var saves: [UUID: () -> Void] = [:]

    func register(_ id: UUID, save: @escaping () -> Void) {
        saves[id] = save
    }

    func unregister(_ id: UUID) {
        saves[id] = nil
    }

    func flush() {
        for save in saves.values { save() }
    }
}
