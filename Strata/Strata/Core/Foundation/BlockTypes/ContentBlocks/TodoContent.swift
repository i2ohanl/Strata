//
//  TodoContent.swift
//  Strata
//

import Foundation

nonisolated struct TodoContent: Hashable, Sendable, Codable {
    var text: String
    var done: Bool

    init(text: String, done: Bool = false) {
        self.text = text
        self.done = done
    }
}
