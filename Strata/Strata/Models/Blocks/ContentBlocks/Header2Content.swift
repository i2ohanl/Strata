//
//  Header2Content.swift
//  Strata
//

import Foundation

nonisolated struct Header2Content: Hashable, Sendable, Codable {
    var text: String

    init(text: String) {
        self.text = text
    }
}
