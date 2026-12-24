//
//  StreakBadgeDropTarget.swift
//  Strata
//

import SwiftUI

extension View {
    /// Tells a badge being carried where this day is, so it can be dropped on it.
    func streakBadgeDropTarget(on day: CalendarDate) -> some View {
        modifier(StreakBadgeDropTarget(day: day))
    }
}

private struct StreakBadgeDropTarget: ViewModifier {
    @Environment(StreakBadgeDragging.self) private var dragging

    let day: CalendarDate

    @State private var frame = CGRect.zero
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                self.frame = frame
                dragging.setFrame(frame, of: day, by: id)
            }
            // A box can be reused for another month's day.
            .onChange(of: day) { old, new in
                dragging.forgetFrame(of: old, by: id)
                dragging.setFrame(frame, of: new, by: id)
            }
            .onDisappear { dragging.forgetFrame(of: day, by: id) }
    }
}
