//
//  DayOverviewPeek.swift
//  Strata
//

import SwiftUI

/// Shows a day's overview over the month's weeks while Option is held and the pointer rests on the day.
struct DayOverviewPeek: ViewModifier {
    let isEnabled: Bool
    let weeks: [[CalendarDate]]
    let overview: (CalendarDate) -> DayOverview

    @State private var peek = DayPeek()
    @State private var size = CGSize.zero

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
            .onContinuousHover { phase in
                let hovered: CalendarDate? = if case let .active(point) = phase { geometry.day(at: point) } else { nil }
                var next = peek
                next.hover(hovered)
                if next != peek { peek = next }
            }
            .onOptionHold { isHeld in
                peek.setOptionHeld(isHeld && isEnabled)
            }
            .onChange(of: isEnabled) { _, isEnabled in
                if !isEnabled { peek.setOptionHeld(false) }
            }
            .task(id: peek.pendingDay) {
                guard peek.pendingDay != nil, (try? await Task.sleep(for: DayPeek.delay)) != nil else { return }
                peek.openPendingDay()
            }
            .background {
                AnchoredPopover(anchor: peek.shownDay.flatMap(anchor(for:))) {
                    peek.shownDay.map(overview)
                }
            }
    }

    private var geometry: MonthWeeksGeometry { MonthWeeksGeometry(weeks: weeks, size: size) }

    /// Opens towards the middle of the month, as the new-item popover does.
    private func anchor(for day: CalendarDate) -> AnchoredPopover<DayOverview?>.Anchor? {
        geometry.frame(of: day).map { frame in
            .init(rect: frame, edge: frame.midX < size.width * 4 / 7 ? .maxX : .minX)
        }
    }
}
