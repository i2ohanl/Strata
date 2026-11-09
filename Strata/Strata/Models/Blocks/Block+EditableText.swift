//
//  Block+EditableText.swift
//  Strata
//

import Foundation

nonisolated extension Block {
    var editableText: String? {
        switch payload {
        case let .text(content): content.text
        case let .header2(content): content.text
        case let .todo(content): content.text
        default: nil
        }
    }
}
