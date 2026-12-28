//
//  SidebarPlacementColumn.swift
//  Strata
//

import SwiftUI

/// The sidebar's rows above and below the band, which stays put while they move around it.
struct SidebarPlacementColumn: View {
    let placement: NewBlockPlacement
    let areas: [Block]
    let projects: [Block]
    let newAreaName: String
    let bandTop: CGFloat

    private static let gap: CGFloat = 6

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            rows(placement.above)
                .frame(height: bandTop - Self.gap, alignment: .bottomLeading)
                .clipped()
            Color.clear
                .frame(height: DialogMetrics.bandHeight + Self.gap * 2)
            rows(placement.below)
                .frame(maxHeight: .infinity, alignment: .topLeading)
                .clipped()
        }
        .frame(width: DialogMetrics.sideColumnWidth, alignment: .leading)
        .frame(maxHeight: .infinity)
        .background(.sideColumn, in: Rectangle())
        // The band says where the item goes.
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func rows(_ entries: [NewBlockPlacement.Entry]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(entries) { entry in
                row(entry.row)
                    .font(.system(size: 13))
                    .lineLimit(1)
                    .padding(.leading, 16 + CGFloat(entry.depth) * DialogMetrics.sidebarIndent)
                    .padding(.trailing, 12)
                    .frame(height: 30)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func row(_ row: SidebarRows.Row) -> some View {
        switch row {
        case let .area(id):
            HStack(spacing: 6) {
                SidebarChevron(isExpanded: true)
                Text(areas.first { $0.id == id }?.areaTitle ?? "")
            }
        case let .project(id, _):
            if case let .project(content)? = projects.first(where: { $0.id == id })?.payload {
                HStack(spacing: 6) {
                    PlacementColorBar()
                        .foregroundStyle(Color(stored: content.color))
                    Text(content.title)
                        .foregroundStyle(.secondary)
                }
            }
        case .newArea:
            HStack(spacing: 6) {
                SidebarChevron(isExpanded: true)
                Text(newAreaName)
                Text("new")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
    }
}
