//
//  View+StreakBadgeDrag.swift
//  Strata
//

import SwiftUI

extension View {
    /// Lets the badge be carried to a day and dropped there. `day` is `nil` on the card.
    func streakBadgeDrag(
        _ streak: Streak, from day: CalendarDate? = nil, place: StreakBadgePlace? = nil,
        onError: @escaping (String) -> Void
    ) -> some View {
        modifier(StreakBadgeDrag(streak: streak, day: day, place: place, onError: onError))
    }
}

private struct StreakBadgeDrag: ViewModifier {
    @Environment(StreakStore.self) private var store
    @Environment(StreakBadgeDragging.self) private var dragging

    let streak: Streak
    let day: CalendarDate?
    let place: StreakBadgePlace?
    let onError: (String) -> Void

    @GestureState private var isDragging = false

    func body(content: Content) -> some View {
        content.gesture(
            DragGesture(minimumDistance: 3, coordinateSpace: .global)
                .updating($isDragging) { _, state, _ in state = true }
                .onChanged { value in
                    if dragging.drag == nil {
                        dragging.begin(streak, from: day, place: place, at: value.startLocation)
                    }
                    dragging.move(to: value.location)
                }
                .onEnded { value in
                    let today = CalendarDate(Date())
                    // A future day just doesn't take it, like anywhere off the days.
                    guard let drop = dragging.finish(at: value.location), drop.day <= today else { return }
                    do {
                        try store.place(drop, today: today)
                    } catch {
                        onError(error.localizedDescription)
                    }
                }
        )
        // A drag the system cuts short never ends, so clear it once the gesture is over.
        .onChange(of: isDragging) { _, isDragging in
            if !isDragging { Task { if dragging.isCarrying(streak.id, from: day) { dragging.cancel() } } }
        }
    }
}
