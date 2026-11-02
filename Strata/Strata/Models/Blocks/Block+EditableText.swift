//
//  Block+EditableText.swift
//  Strata
//

import Foundation

nonisolated extension Block {
    /// The text of a block that has a text field (`text`, `header_2`, `todo`);
    /// `nil` for every other type.
    var editableText: String? {
        switch payload {
        case let .text(content): content.text
        case let .header2(content): content.text
        case let .todo(content): content.text
        default: nil
        }
    }
}
