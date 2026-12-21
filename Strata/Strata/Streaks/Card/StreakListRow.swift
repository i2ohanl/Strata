//
//  StreakListRow.swift
//  Strata
//

import SwiftUI

struct StreakListRow: View {
    let streak: Streak
    let progress: StreakProgress
    let today: CalendarDate

    private var isDueToday: Bool { progress.isDue(on: today) }

    var body: some View {
        HStack(spacing: 10) {
            StreakCardBadge(streak: streak, isMarkedToday: progress.isMarkedToday, isDueToday: isDueToday)
            VStack(alignment: .leading, spacing: 1) {
                Text(streak.name)
                    .fontWeight(.medium)
                    .lineLimit(1)
                Text(progress.dueText(today: today))
                    .font(.system(size: 11))
                    .foregroundStyle(isDueToday ? AnyShapeStyle(.streakDue) : AnyShapeStyle(.secondary))
            }
            Spacer(minLength: 0)
            Text("\(progress.count)")
                .font(.system(size: 17, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(Color(stored: streak.color.count))
        }
    }
}
