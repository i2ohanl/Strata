//
//  CloudContent.swift
//  Strata
//

import Foundation

nonisolated struct CloudContent: Hashable, Sendable, Codable {
    var title: String
    var color: String?
    var description: String?
    var location: String?

    init(title: String, color: String? = nil, description: String? = nil, location: String? = nil) {
        self.title = title
        self.color = color
        self.description = description
        self.location = location
    }
}
