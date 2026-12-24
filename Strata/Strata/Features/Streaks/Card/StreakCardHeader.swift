//
//  StreakCardHeader.swift
//  Strata
//

import SwiftUI

/// Laid out like `AreaRow`, so its chevron and checkbox line up with the sidebar's.
struct StreakCardHeader<NewForm: View>: View {
    let size: StreakCardSize
    let isEmpty: Bool
    let canCreate: Bool
    /// `nil` leaves the checkbox out.
    let showsBadges: Bool?
    @Binding var isShowingNewForm: Bool
    let focus: FocusState<StreakCardFocus?>.Binding
    var onSetSize: (StreakCardSize) -> Void
    var onSetShowsBadges: (Bool) -> Void
    @ViewBuilder let newForm: NewForm

    @State private var isHovered = false
    @State private var isHighlighted = false

    private var isExpanded: Bool { size != .collapsed }

    var body: some View {
        HStack(spacing: 2) {
            if isEmpty {
                title
            } else {
                title
                    .streakCardControl(.header, focus: focus, onHighlightChange: { isHighlighted = $0 }) {
                        onSetSize(size.afterHeaderClick)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Streaks")
                    .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { onSetSize(size.afterHeaderClick) }
                    .padding(.trailing, 6)
            }
            if isExpanded {
                if !isEmpty { sizeButton }
                newButton
            }
            if let showsBadges, !isEmpty {
                CalendarFilterCheckbox(
                    color: .areaCheckbox, state: showsBadges ? .all : .none, onSet: onSetShowsBadges)
                    .opacity(isExpanded || isHovered || showsBadges ? 1 : 0)
                    .padding(.leading, 4)
            }
        }
        .frame(height: 19)
        .sidebarRowBox(isHovered: false, isHighlighted: isHighlighted && !isEmpty)
        .onHover { isHovered = $0 }
    }

    private var title: some View {
        HStack(spacing: 6) {
            if !isEmpty { SidebarChevron(isExpanded: isExpanded) }
            Text("Streaks")
            Spacer(minLength: 0)
        }
    }

    private var sizeButton: some View {
        let other: StreakCardSize = size == .grid ? .list : .grid
        return Button { onSetSize(other) } label: {
            Image(systemName: other == .list ? "list.bullet" : "square.grid.2x2")
        }
        .help(other == .list ? "Show as a list" : "Show as a grid")
        .accessibilityLabel(other == .list ? "Show as a list" : "Show as a grid")
        .buttonStyle(IconButtonStyle())
    }

    private var newButton: some View {
        Button { isShowingNewForm = true } label: { Image(systemName: "plus") }
            .help(canCreate ? "New streak" : "Delete a streak to add another")
            .accessibilityLabel("New Streak")
            .buttonStyle(IconButtonStyle())
            .disabled(!canCreate)
            .popover(isPresented: $isShowingNewForm, arrowEdge: .trailing) { newForm }
    }
}
