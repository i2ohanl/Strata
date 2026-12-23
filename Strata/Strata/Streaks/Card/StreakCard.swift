//
//  StreakCard.swift
//  Strata
//

import SwiftUI

/// The whole streak feature's place in the sidebar.
struct StreakCard: View {
    @Environment(StreakStore.self) private var store

    /// Only where there is a calendar to hide them from.
    let allowsHidingBadges: Bool
    let focus: FocusState<StreakCardFocus?>.Binding
    /// Tab past the last stop, or Shift-Tab past the first.
    var onLeave: (SidebarHighlight.Direction) -> Void

    private enum FormTarget: Equatable {
        case new
        case edit(Streak.ID)
    }

    @State private var formTarget: FormTarget?
    @State private var streakPendingDelete: Streak?
    @State private var errorMessage: String?

    private static let columnSpacing: CGFloat = 16
    private static let rowSpacing: CGFloat = 12

    private var size: StreakCardSize { store.streaks.isEmpty ? .grid : store.cardSize }

    var body: some View {
        TimelineView(.everyMinute) { context in
            let today = CalendarDate(context.date)
            VStack(alignment: .leading, spacing: Self.rowSpacing) {
                header(today: today)
                    .geometryGroup()
                if !store.streaks.isEmpty {
                    switch size {
                    case .collapsed: EmptyView()
                    case .grid: grid(today: today)
                    case .list: list(today: today)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, size == .collapsed ? 4 : 10)
            .background(.streakCard)
            .clipShape(RoundedRectangle(cornerRadius: size == .collapsed ? 6 : 10))
            .geometryGroup()
        }
        .onKeyPress(phases: [.down, .repeat], action: handleKey)
        .padding(.horizontal, 6)
        .padding(.bottom, 8)
        .onAppear { perform(store.load) }
        .errorAlert("Couldn't save that change", message: $errorMessage)
        .alert(
            "Delete “\(streakPendingDelete?.name ?? "")”?",
            isPresented: Binding(get: { streakPendingDelete != nil }, set: { if !$0 { streakPendingDelete = nil } })
        ) {
            Button("Delete", role: .destructive) {
                if let id = streakPendingDelete?.id { perform { try store.delete(id: id) } }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The streak and all its badges on the calendar are removed for good.")
        }
    }

    private func header(today: CalendarDate) -> some View {
        StreakCardHeader(
            size: size,
            isEmpty: store.streaks.isEmpty,
            canCreate: store.canCreate,
            showsBadges: allowsHidingBadges ? store.showsBadgesOnCalendar : nil,
            isShowingNewForm: isShowingForm(.new),
            focus: focus,
            onSetSize: { size in withAnimation(.snappy) { perform { try store.setCardSize(size) } } },
            onSetShowsBadges: { shown in perform { try store.setShowsBadgesOnCalendar(shown) } }
        ) {
            StreakForm(onCancel: { formTarget = nil }) { draft in
                try store.create(
                    name: draft.name, icon: draft.icon, color: draft.color, daysPerWeek: draft.daysPerWeek, today: today)
                formTarget = nil
            }
        }
    }

    private func grid(today: CalendarDate) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: Self.columnSpacing), count: 2)
        return LazyVGrid(columns: columns, spacing: Self.rowSpacing) {
            ForEach(store.streaks) { streak in
                let progress = store.progress(of: streak, today: today)
                item(streak, progress: progress, today: today) {
                    StreakGridCell(streak: streak, progress: progress, today: today)
                }
            }
        }
    }

    private func list(today: CalendarDate) -> some View {
        VStack(spacing: Self.rowSpacing) {
            ForEach(store.streaks) { streak in
                let progress = store.progress(of: streak, today: today)
                item(streak, progress: progress, today: today) {
                    StreakListRow(streak: streak, progress: progress, today: today)
                }
            }
        }
    }

    /// What the grid and the list share: a click marks today, a right-click edits or deletes.
    private func item(
        _ streak: Streak, progress: StreakProgress, today: CalendarDate, @ViewBuilder label: () -> some View
    ) -> some View {
        label()
            .streakCardControl(.streak(streak.id), focus: focus) { perform { try store.toggleToday(streak.id, today: today) } }
            .streakBadgeDrag(streak) { errorMessage = $0 }
            .help(progress.isMarkedToday ? "Remove today’s mark" : "Mark today · \(progress.dueText(today: today))")
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(streak.name), \(progress.count)")
            .accessibilityValue(progress.isMarkedToday ? "Marked today" : progress.dueText(today: today))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { perform { try store.toggleToday(streak.id, today: today) } }
            .contextMenu {
                Button("Edit…") { formTarget = .edit(streak.id) }
                Button("Delete…") { streakPendingDelete = streak }
            }
            .popover(isPresented: isShowingForm(.edit(streak.id)), arrowEdge: .trailing) {
                StreakForm(editing: streak, today: today, onCancel: { formTarget = nil }) { draft in
                    try store.update(
                        id: streak.id, name: draft.name, icon: draft.icon, color: draft.color,
                        daysPerWeek: draft.daysPerWeek, today: today)
                    formTarget = nil
                }
            }
    }

    private func handleKey(_ press: KeyPress) -> KeyPress.Result {
        guard formTarget == nil, let stop = focus.wrappedValue else { return .ignored }
        switch press.key {
        case .tab: moveFocus(.next, from: stop, leavesAtEnd: true)
        case .backTab: moveFocus(.previous, from: stop, leavesAtEnd: true)
        case .downArrow: moveFocus(.next, from: stop, leavesAtEnd: false)
        case .upArrow: moveFocus(.previous, from: stop, leavesAtEnd: false)
        default: return .ignored
        }
        return .handled
    }

    private func moveFocus(_ direction: SidebarHighlight.Direction, from stop: StreakCardFocus, leavesAtEnd: Bool) {
        if let next = store.cardFocusOrder.stop(direction, from: stop) {
            focus.wrappedValue = next
        } else if leavesAtEnd {
            onLeave(direction)
        }
    }

    private func isShowingForm(_ target: FormTarget) -> Binding<Bool> {
        Binding(
            get: { formTarget == target },
            set: { if $0 { formTarget = target } else if formTarget == target { formTarget = nil } })
    }

    private func perform(_ action: () throws -> Void) {
        do {
            try action()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
