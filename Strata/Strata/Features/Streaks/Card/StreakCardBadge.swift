//
//  StreakCardBadge.swift
//  Strata
//

import SwiftUI

/// On the card a badge also says how today stands: a tick once marked, a dot while it is the last day to.
struct StreakCardBadge: View {
    let streak: Streak
    let isMarkedToday: Bool
    let isDueToday: Bool

    var body: some View {
        StreakBadge(icon: streak.icon, color: streak.color, size: 28)
            .overlay(alignment: .topTrailing) {
                if isMarkedToday {
                    corner(.streakTick, size: 12) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 7, weight: .heavy))
                            .foregroundStyle(.onLightFill)
                    }
                    .offset(x: 4, y: -3)
                } else if isDueToday {
                    corner(.streakDue, size: 9) { EmptyView() }
                        .offset(x: 2, y: -1)
                }
            }
    }

    /// The ring in the window's colour lifts the mark off the badge.
    private func corner(_ color: Color, size: CGFloat, @ViewBuilder content: () -> some View) -> some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .overlay(content: content)
            .background(Circle().fill(.windowSurface).padding(-1.5))
    }
}
