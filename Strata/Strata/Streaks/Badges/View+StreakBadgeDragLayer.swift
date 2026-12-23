//
//  View+StreakBadgeDragLayer.swift
//  Strata
//

import SwiftUI

extension View {
    /// Over the whole window, so a badge can be carried from the card in the sidebar to a day in the calendar.
    func streakBadgeDragLayer() -> some View {
        modifier(StreakBadgeDragLayer())
    }
}

private struct StreakBadgeDragLayer: ViewModifier {
    @State private var dragging = StreakBadgeDragging(badgeSize: DayStreakBadges.badgeSize)

    func body(content: Content) -> some View {
        content
            .environment(dragging)
            .overlay {
                GeometryReader { geometry in
                    if let drag = dragging.drag {
                        let origin = geometry.frame(in: .global).origin
                        StreakBadge(icon: drag.streak.icon, color: drag.streak.color, size: dragging.badgeSize)
                            .rotationEffect(.degrees(tilt(of: drag)))
                            .shadow(color: .dropShadow, radius: 4, y: 2)
                            .position(x: drag.badgeCenter.x - origin.x, y: drag.badgeCenter.y - origin.y)
                    }
                }
                .allowsHitTesting(false)
            }
    }

    /// Leans as it will on the day under it, so it doesn't turn when let go.
    private func tilt(of drag: StreakBadgeDragging.Drag) -> Double {
        guard let day = dragging.day(at: drag.badgeCenter) ?? drag.fromDay else { return 0 }
        return StreakBadgeTilt.degrees(streak: drag.streak.id, day: day)
    }
}
