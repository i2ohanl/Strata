//
//  DayOverviewList.swift
//  Strata
//

import SwiftUI

struct DayOverviewList: View {
    let list: DayOverviewLayout.List
    let color: (Block) -> Color

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                section("Anytime", list.untimed)
                if !list.untimed.isEmpty && !list.timed.isEmpty { Divider() }
                section("Timed", list.timed)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    @ViewBuilder
    private func section(_ title: String, _ entries: [BlockOnDay]) -> some View {
        if !entries.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                ForEach(entries) { DayOverviewRow(entry: $0, color: color($0.block)) }
            }
        }
    }
}
