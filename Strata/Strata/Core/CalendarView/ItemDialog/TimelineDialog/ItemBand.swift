//
//  ItemBand.swift
//  Strata
//

import SwiftUI

/// The new item as a band of its colour: its times on the timeline, as long as it lasts, and its title over the form.
struct ItemBand<Title: View>: View {
    let look: ItemBandLook
    let color: Color
    let times: String
    let length: String?
    /// How far it runs down the timeline; the title's part always has the band's own height.
    let timelineHeight: CGFloat
    @ViewBuilder let title: Title

    private var height: CGFloat { max(timelineHeight, DialogMetrics.bandHeight) }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(times).fontWeight(.semibold)
                if let length { Text(length) }
            }
            .font(.system(size: 13))
            .monospacedDigit()
            .lineLimit(1)
            .foregroundStyle(timesInk)
            .padding(.leading, 12)
            .padding(.top, look == .task ? 11 : 17)
            .frame(width: DialogMetrics.sideColumnWidth - ItemTimeline.gutter, height: height, alignment: .topLeading)
            .background { fill(in: timelineShape) }

            title
                .foregroundStyle(look == .event ? AnyShapeStyle(color.onFill) : AnyShapeStyle(.primary))
                .padding(.leading, DialogMetrics.formInset)
                .padding(.trailing, DialogMetrics.trailingInset)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: DialogMetrics.bandHeight)
                .background { fill(in: UnevenRoundedRectangle()) }
        }
        .overlay(alignment: .top) {
            if look == .task {
                Rectangle().fill(color).frame(height: 3)
            }
        }
        .padding(.leading, ItemTimeline.gutter)
    }

    private var timelineShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 10)
    }

    @ViewBuilder
    private func fill(in shape: UnevenRoundedRectangle) -> some View {
        switch look {
        case .event: shape.fill(color)
        // Solid underneath, so the hours don't show through.
        case .cloud: shape.fill(.windowSurface).overlay { shape.fill(color.opacity(.soft)) }
        case .task: EmptyView()
        }
    }

    private var timesInk: Color {
        look == .event ? color.onFill : color
    }
}
