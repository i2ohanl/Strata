//
//  UndoCaretTarget.swift
//  Strata
//

import Foundation

nonisolated enum UndoCaretTarget {
    struct Target: Equatable {
        let id: UUID
        let offset: Int?
    }

    /// The caret goes in the last restored block with words; if nothing was restored,
    /// in the nearest block with words above the first one that vanished.
    static func target(restoredIDs: [UUID], pageBefore: [Block], pageAfter: [Block]) -> Target? {
        let putBack = Set(restoredIDs)
        if let block = pageAfter.last(where: { putBack.contains($0.id) && $0.editableText != nil }) {
            let earlier = pageBefore.first { $0.id == block.id }?.editableText
            return Target(id: block.id, offset: endOfChange(from: earlier, to: block.editableText))
        }

        let remaining = Set(pageAfter.map(\.id))
        guard let vanished = pageBefore.firstIndex(where: { !remaining.contains($0.id) }),
              let above = pageBefore[..<vanished].last(where: { remaining.contains($0.id) && $0.editableText != nil })
        else { return nil }
        return Target(id: above.id, offset: nil)
    }

    /// Where the change from `old` ends in `new`; `nil` (the end) when there is nothing to compare.
    private static func endOfChange(from old: String?, to new: String?) -> Int? {
        guard let old, let new, old != new else { return nil }
        let oldCharacters = Array(old), newCharacters = Array(new)
        let sharedStart = zip(oldCharacters, newCharacters).prefix { $0 == $1 }.count
        let room = min(oldCharacters.count, newCharacters.count) - sharedStart
        let sharedEnd = zip(oldCharacters.reversed(), newCharacters.reversed())
            .prefix { $0 == $1 }.count
        return newCharacters.count - min(sharedEnd, room)
    }
}
