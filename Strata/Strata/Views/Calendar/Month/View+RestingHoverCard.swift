//
//  View+RestingHoverCard.swift
//  Strata
//

import SwiftUI

extension View {
    /// Shows the item's card once the pointer has rested on it, so sweeping across the grid doesn't flash cards.
    func restingHoverCard(isHovered: Bool, isShowing: Binding<Bool>,
                          entry: BlockOnDay, project: ProjectContent?) -> some View {
        modifier(RestingHoverCard(isHovered: isHovered, isShowing: isShowing, entry: entry, project: project))
    }
}

private struct RestingHoverCard: ViewModifier {
    private static let delay = Duration.milliseconds(500)

    let isHovered: Bool
    @Binding var isShowing: Bool
    let entry: BlockOnDay
    let project: ProjectContent?

    func body(content: Content) -> some View {
        content
            .task(id: isHovered) {
                guard isHovered else {
                    isShowing = false
                    return
                }
                try? await Task.sleep(for: Self.delay)
                if !Task.isCancelled { isShowing = true }
            }
            .popover(isPresented: $isShowing, arrowEdge: .top) {
                CalendarItemHoverCard(entry: entry, project: project)
            }
    }
}
