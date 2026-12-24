//
//  NoteContent.swift
//  Strata
//

import Foundation

nonisolated struct NoteContent: Hashable, Sendable, Codable {
    var title: String

    init(title: String) {
        self.title = title
    }
}
