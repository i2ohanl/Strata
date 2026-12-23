//
//  DayStreakBadges.swift
//  Strata
//

import SwiftUI

/// The day's streak badges, laid over its box at their saved places.
struct DayStreakBadges: View {
    @Environment(StreakStore.self) private var store
    @Environment(StreakBadgeDragging.self) private var dragging

    let day: CalendarDate

    @State private var errorMessage: String?

    static let badgeSize: CGFloat = 22

    var body: some View {
        if store.showsBadgesOnCalendar {
            GeometryReader { geometry in
                ForEach(store.badges(on: day)) { badge in
                    badgeView(badge)
                        .position(badge.place.center(in: geometry.size, badgeSize: Self.badgeSize))
                }
            }
            .errorAlert("Couldn't change that badge", message: $errorMessage)
        }
    }

    private func badgeView(_ badge: StreakStore.DayBadge) -> some View {
        StreakBadge(icon: badge.streak.icon, color: badge.streak.color, size: Self.badgeSize)
            .rotationEffect(.degrees(StreakBadgeTilt.degrees(streak: badge.streak.id, day: day)))
            .contentShape(Circle())
            .help(badge.streak.name)
            // Taken here, so a double-click on a badge doesn't open the new-item popover under it.
            .onTapGesture(count: 2) {}
            .streakBadgeDrag(badge.streak, from: day, place: badge.place) { errorMessage = $0 }
            // Hidden rather than removed while carried, or its drag would end with it.
            .opacity(dragging.isCarrying(badge.streak.id, from: day) ? 0 : 1)
            .contextMenu {
                Button("Remove") { remove(badge) }
            }
            .accessibilityElement()
            .accessibilityLabel("\(badge.streak.name) streak")
            .accessibilityAction(named: "Remove") { remove(badge) }
    }

    private func remove(_ badge: StreakStore.DayBadge) {
        do {
            try store.unmark(badge.streak.id, on: day)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
