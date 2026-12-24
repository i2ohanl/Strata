//
//  StreakGridCell.swift
//  Strata
//

import SwiftUI

struct StreakGridCell: View {
    let streak: Streak
    let progress: StreakProgress
    let today: CalendarDate

    var body: some View {
        HStack(spacing: 8) {
            StreakCardBadge(
                streak: streak, isMarkedToday: progress.isMarkedToday, isDueToday: progress.isDue(on: today))
            VStack(alignment: .leading, spacing: 0) {
                Text("\(progress.count)")
                    .font(.system(size: 15, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(Color(stored: streak.color.count))
                Text(streak.name)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
    }
}
