//
//  ItemProjects.swift
//  Strata
//

import SwiftUI

/// The projects an item can belong to, and the colours they give their items.
struct ItemProjects {
    let blocks: [Block]

    func content(of id: UUID?) -> ProjectContent? {
        guard case let .project(content)? = blocks.first(where: { $0.id == id })?.payload else { return nil }
        return content
    }

    func color(of draft: CalendarItemDraft) -> Color {
        Color(stored: draft.colorHex ?? content(of: draft.projectID)?.color)
    }

    func color(of block: Block) -> Color {
        block.displayColor(projectColor: content(of: block.parentID)?.color)
    }
}
