//
//  DayOverviewRow.swift
//  Strata
//

import SwiftUI

struct DayOverviewRow: View {
    let entry: BlockOnDay
    let color: Color

    private static let markWidth: CGFloat = 11

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            mark.frame(width: Self.markWidth)
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.block.calendarTitle)
                    .fontWeight(.medium)
                    .strikethrough(isDone)
                    .foregroundStyle(color.opacity(isDone ? .firm : nil))
                    .lineLimit(1)
                Text(entry.overviewTime)
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityValue(entry.isTask ? (isDone ? "Done" : "Not done") : "")
    }

    @ViewBuilder
    private var mark: some View {
        switch entry.block.payload {
        case .task:
            Circle()
                .fill(isDone ? color.opacity(.firm) : .clear)
                .strokeBorder(color.opacity(isDone ? .firm : nil), lineWidth: 1.5)
                .frame(height: Self.markWidth)
                .padding(.top, 3)
        case .cloud:
            Capsule().fill(color.opacity(.soft))
        default:
            Rectangle().fill(color).frame(width: 3)
        }
    }

    private var isDone: Bool { entry.isDoneTask }
}
