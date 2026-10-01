//
//  Block+Words.swift
//  Strata
//

import Foundation

nonisolated extension Block {
    /// The words of a block with a text field — `text`, `header_2`, `todo` —
    /// and `nil` for every other type, which has nowhere to put a caret.
    var words: String? {
        switch kind {
        case let .text(content): content.text
        case let .header2(content): content.text
        case let .todo(content): content.text
        case .event, .task, .cloud, .note, .project: nil
        }
    }
}
