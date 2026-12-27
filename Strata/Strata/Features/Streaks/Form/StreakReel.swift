//
//  StreakReel.swift
//  Strata
//

import SwiftUI

/// A looping strip of circles, like a slot machine's, that selects whatever stops in the ring.
struct StreakReel<Item: Hashable, Circle: View>: View {
    let label: String
    let items: [Item]
    let itemName: (Item) -> String
    @Binding var selection: Item
    private let circle: (Item) -> Circle

    private let rows: ReelRows
    @State private var position: ScrollPosition
    @State private var centeredRow: Int
    @State private var phase = ScrollPhase.idle
    @State private var dragStartOffset: CGFloat?
    @FocusState private var isFocused: Bool

    private let shape = RoundedRectangle(cornerRadius: 14)

    init(
        _ label: String, items: [Item], selection: Binding<Item>, itemName: @escaping (Item) -> String,
        @ViewBuilder circle: @escaping (Item) -> Circle
    ) {
        self.label = label
        self.items = items
        self.itemName = itemName
        _selection = selection
        self.circle = circle
        let rows = ReelRows(
            itemCount: items.count, rowHeight: StreakReelSize.row, visibleHeight: StreakReelSize.height)
        let startRow = rows.startRow(for: items.firstIndex(of: selection.wrappedValue) ?? 0)
        self.rows = rows
        _centeredRow = State(initialValue: startRow)
        _position = State(initialValue: ScrollPosition(y: rows.offset(centering: startRow)))
    }

    var body: some View {
        ScrollView(.vertical) {
            LazyVStack(spacing: 0) {
                ForEach(0..<rows.count, id: \.self) { row in
                    circle(items[rows.item(at: row)])
                        .frame(width: StreakReelSize.circle, height: StreakReelSize.circle)
                        .visualEffect { content, proxy in
                            let middle = proxy.frame(in: .scrollView).midY - StreakReelSize.height / 2
                            return content.scaleEffect(1 - 0.14 * min(abs(middle) / StreakReelSize.row, 2))
                        }
                        .frame(width: StreakReelSize.width, height: StreakReelSize.row)
                        .contentShape(Rectangle())
                        .onTapGesture { spin(to: row) }
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollPosition($position)
        .scrollTargetBehavior(ReelSnapping(rows: rows))
        .onScrollGeometryChange(for: Int.self) { rows.centeredRow(at: $0.contentOffset.y) } action: { _, row in
            // Laying out the reel scrolls it too, and that mustn't pick anything.
            if phase != .idle || dragStartOffset != nil {
                center(row)
            } else if row != centeredRow {
                position.scrollTo(y: rows.offset(centering: centeredRow))
            }
        }
        .onScrollPhaseChange { _, newPhase, context in
            phase = newPhase
            let offset = rows.offset(centering: centeredRow)
            if newPhase == .idle, dragStartOffset == nil, abs(context.geometry.contentOffset.y - offset) > 0.5 {
                spin(to: centeredRow)
            }
        }
        .simultaneousGesture(drag)
        .mask(fadedEnds)
        .frame(width: StreakReelSize.width, height: StreakReelSize.height)
        .background(.streakReelTrack, in: shape)
        .overlay {
            SwiftUI.Circle()
                .strokeBorder(.onDarkFill, lineWidth: 2)
                .frame(width: StreakReelSize.circle + 6, height: StreakReelSize.circle + 6)
                .allowsHitTesting(false)
        }
        .overlay(shape.strokeBorder(isFocused ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear)))
        .clipShape(shape)
        .focusable()
        .focused($isFocused)
        .focusEffectDisabled()
        .onKeyPress(keys: [.upArrow, .downArrow], phases: [.down, .repeat]) { press in
            spin(to: centeredRow + (press.key == .downArrow ? 1 : -1))
            return .handled
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(itemName(selection))
        .accessibilityAdjustableAction { spin(to: centeredRow + ($0 == .increment ? 1 : -1)) }
    }

    private var fadedEnds: some View {
        LinearGradient(
            stops: [
                .init(color: .clear, location: 0), .init(color: .onDarkFill, location: 0.32),
                .init(color: .onDarkFill, location: 0.68), .init(color: .clear, location: 1),
            ],
            startPoint: .top, endPoint: .bottom)
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                let start = dragStartOffset ?? rows.offset(centering: centeredRow)
                dragStartOffset = start
                position.scrollTo(y: start - value.translation.height)
            }
            .onEnded { _ in
                dragStartOffset = nil
                spin(to: centeredRow)
            }
    }

    private func center(_ row: Int) {
        centeredRow = row
        selection = items[rows.item(at: row)]
    }

    private func spin(to row: Int) {
        let row = rows.clamped(row)
        center(row)
        withAnimation(.snappy) { position.scrollTo(y: rows.offset(centering: row)) }
    }
}

nonisolated enum StreakReelSize {
    static let circle: CGFloat = 52
    static let row: CGFloat = 58
    static let width: CGFloat = 68
    static let height: CGFloat = 140
}

private struct ReelSnapping: ScrollTargetBehavior {
    let rows: ReelRows

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        target.rect.origin.y = rows.offset(centering: rows.centeredRow(at: target.rect.minY))
    }
}
