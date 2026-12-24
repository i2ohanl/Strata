//
//  Block+AreaTitle.swift
//  Strata
//

import Foundation

nonisolated extension Block {
    /// `nil` for a block that isn't an area.
    var areaTitle: String? {
        guard case let .area(content) = payload else { return nil }
        return content.title
    }
}
