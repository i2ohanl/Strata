//
//  ItemBand.swift
//  Strata
//

import SwiftUI

enum ItemBandLook {
    /// A solid block.
    case event
    /// The same block, muted.
    case cloud
    /// A line at its time.
    case task
}

/// How the band's timeline end is drawn.
enum ItemBandEnd {
    case lasting(CGFloat)
    /// No end time yet, so it fades out.
    case open
    /// It would end before it starts, so only its start is marked.
    case impossible
}

/// The new item as a band of its colour: its times on the timeline, as long as it lasts, and its title over the form.
struct ItemBand<Title: View>: View {
    let look: ItemBandLook
    let color: Color
    let times: [String]
    let length: String?
    let end: ItemBandEnd
    let leading: CGFloat
    @ViewBuilder let title: Title

    private static var cornerRadius: CGFloat { 10 }
    private static var openHeight: CGFloat { 115 }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            label
                .font(.system(size: 13))
                .monospacedDigit()
                .lineLimit(1)
                .foregroundStyle(isSolid && !isLine ? color.onFill : color)
                .padding(.leading, 12)
                .frame(width: DialogMetrics.sideColumnWidth - leading, height: height, alignment: .topLeading)
                .background { timelineFill }

            title
                .foregroundStyle(isSolid ? AnyShapeStyle(color.onFill) : AnyShapeStyle(.primary))
                .padding(.leading, DialogMetrics.formInset)
                .padding(.trailing, DialogMetrics.trailingInset)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: DialogMetrics.bandHeight)
                .background {
                    fill(in: UnevenRoundedRectangle(
                        bottomLeadingRadius: height < DialogMetrics.bandHeight || isLine ? Self.cornerRadius : 0))
                }
        }
        .overlay(alignment: .topLeading) {
            if isLine {
                Rectangle().fill(color)
                    .frame(width: look == .task ? nil : DialogMetrics.sideColumnWidth - leading, height: 3)
            }
        }
        .padding(.leading, leading)
        .animation(.snappy, value: leading)
    }

    private var isSolid: Bool { look == .event }

    /// Drawn as a line at its start, with nothing below.
    private var isLine: Bool {
        if case .impossible = end { return true }
        return look == .task
    }

    private var height: CGFloat {
        switch end {
        case let .lasting(height) where look != .task: height
        case .open: Self.openHeight
        default: DialogMetrics.bandHeight
        }
    }

    // MARK: - Times

    @ViewBuilder
    private var label: some View {
        if height < 58 {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { timesText; lengthText }
                timesText
            }
            .frame(height: height)
        } else {
            VStack(alignment: .leading, spacing: 2) { timesText; lengthText }
                .padding(.top, isLine ? 11 : times.count > 1 ? 9 : 17)
        }
    }

    private var timesText: some View {
        ForEach(times, id: \.self) { Text($0).fontWeight(.semibold) }
    }

    @ViewBuilder
    private var lengthText: some View {
        if let length { Text(length) }
    }

    // MARK: - Fills

    @ViewBuilder
    private var timelineFill: some View {
        if !isLine {
            if case .open = end {
                fill(in: UnevenRoundedRectangle(topLeadingRadius: Self.cornerRadius))
                    .mask {
                        LinearGradient(stops: [.init(color: color, location: 0.45), .init(color: .clear, location: 1)],
                                       startPoint: .top, endPoint: .bottom)
                    }
            } else {
                fill(in: UnevenRoundedRectangle(topLeadingRadius: Self.cornerRadius,
                                                bottomLeadingRadius: Self.cornerRadius))
            }
        }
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
}
