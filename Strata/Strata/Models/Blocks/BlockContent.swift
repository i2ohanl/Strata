//
//  BlockContent.swift
//  Strata
//

import Foundation

// The `content` blob, per type (§4). Every type has one; only calendar types
// also have a `time`.
//
// `color` is `String?` because §4 and §5 fix neither its encoding nor its
// palette — only that it is optional, and that §4's derivation walks
// own colour -> project colour -> neutral default. Deciding the encoding is a
// separate decision, and a leaf one: it changes this type and nothing else.

nonisolated struct EventContent: Hashable, Sendable, Codable {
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

/// §4: a cloud normally *does* set its own colour — unlike an event, where an
/// own colour is a rare override and the project usually wins.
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

nonisolated struct NoteContent: Hashable, Sendable, Codable {
    var title: String

    init(title: String) {
        self.title = title
    }
}

/// §4: a checklist line with no date. If it needs one it should become a
/// `task` — that conversion is deferred, so nothing here anticipates it.
nonisolated struct TodoContent: Hashable, Sendable, Codable {
    var text: String
    var done: Bool

    init(text: String, done: Bool = false) {
        self.text = text
        self.done = done
    }
}

/// §4: plain string in v1. Rich text is deferred and accepted as a small
/// future migration.
nonisolated struct TextContent: Hashable, Sendable, Codable {
    var text: String

    init(text: String) {
        self.text = text
    }
}

/// §4: a second-level heading. Same shape as `text`, but its own type so the
/// two can diverge independently.
nonisolated struct Header2Content: Hashable, Sendable, Codable {
    var text: String

    init(text: String) {
        self.text = text
    }
}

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
