//
//  TextContent.swift
//  Strata
//

import Foundation

nonisolated struct TextContent: Hashable, Sendable, Codable {
    var text: String

    init(text: String) {
        self.text = text
    }
}
