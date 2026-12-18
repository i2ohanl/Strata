//
//  ProjectContent.swift
//  Strata
//

import Foundation

nonisolated struct ProjectContent: Hashable, Sendable, Codable {
    var title: String
    var color: String?
    var description: String?

    init(title: String, color: String? = nil, description: String? = nil) {
        self.title = title
        self.color = color
        self.description = description
    }
}
