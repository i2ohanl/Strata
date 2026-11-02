//
//  TaskContent.swift
//  Strata
//

import Foundation

nonisolated struct TaskContent: Hashable, Sendable, Codable {
    var title: String
    var color: String?
    var description: String?
    var done: Bool

    init(title: String, color: String? = nil, description: String? = nil, done: Bool = false) {
        self.title = title
        self.color = color
        self.description = description
        self.done = done
    }
}
