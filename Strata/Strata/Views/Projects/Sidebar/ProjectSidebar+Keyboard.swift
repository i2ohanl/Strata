//
//  ProjectSidebar+Keyboard.swift
//  Strata
//

import SwiftUI

extension ProjectSidebar {
    func isHighlighted(_ id: UUID) -> Bool {
        isListFocused && highlight.shownRowID == id
    }

    func startRowID(in rows: SidebarRows) -> UUID? {
        let openProjectID = mode == .project ? selection : nil
        return openProjectID.flatMap(rows.nearestShownRowID) ?? rows.firstRowID
    }

    private var isNamingArea: Bool { renamingAreaID != nil || newArea != nil }

    func handleKey(_ press: KeyPress, in rows: SidebarRows) -> KeyPress.Result {
        guard !isNamingArea else { return .ignored }
        switch press.key {
        case .tab: moveHighlight(.next, in: rows, leavesAtEnd: true)
        case .backTab: moveHighlight(.previous, in: rows, leavesAtEnd: true)
        case .downArrow: moveHighlight(.next, in: rows, leavesAtEnd: false)
        case .upArrow: moveHighlight(.previous, in: rows, leavesAtEnd: false)
        case .return where press.phase == .down && highlight.shownRowID != nil: activateHighlightedRow()
        // Handled, or the list would select, and so open, the project whose name starts with it.
        case _ where press.isTyping: break
        default: return .ignored
        }
        return .handled
    }

    private func activateHighlightedRow() {
        guard let id = highlight.shownRowID else { return }
        let area = store.areas.first { $0.id == id }
        switch mode {
        case .project:
            if area != nil { toggleCollapsed(id) } else { onOpenProject(id) }
        case .calendar:
            let projectIDs = area.map { store.projectsInBranch(of: $0).map(\.id) } ?? [id]
            if let state = filterState(of: projectIDs) { setShown(state.showsAfterClick, projectIDs) }
        }
    }

    var areaActions: AreaActions? {
        guard allowsShortcuts, !isNamingArea else { return nil }
        // Other projects isn't in the sidebar while empty.
        let shownIDs = store.areas.filter { $0.id != store.defaultAreaID || !$0.children.isEmpty }.map(\.id)
        let areaID = highlightedAreaID
        return AreaActions(
            open: setCollapsedAction(false, areaIDs: areaID.map { [$0] } ?? []),
            close: setCollapsedAction(true, areaIDs: areaID.map { [$0] } ?? []),
            openAll: setCollapsedAction(false, areaIDs: shownIDs),
            closeAll: setCollapsedAction(true, areaIDs: shownIDs))
    }

    /// The highlighted area, or the one holding the highlighted project.
    private var highlightedAreaID: UUID? {
        guard isListFocused, let id = highlight.shownRowID else { return nil }
        return store.projects.first { $0.id == id }.flatMap(\.parentID) ?? id
    }

    /// `nil` when every one of them is already that way.
    private func setCollapsedAction(_ collapsed: Bool, areaIDs: [UUID]) -> (() -> Void)? {
        guard areaIDs.contains(where: { store.collapsedAreaIDs.contains($0) != collapsed }) else { return nil }
        return { withAnimation(.snappy) { perform { try store.setCollapsed(collapsed, areaIDs: areaIDs) } } }
    }

    private func moveHighlight(_ direction: SidebarHighlight.Direction, in rows: SidebarRows, leavesAtEnd: Bool) {
        let moved = highlight.move(direction, in: rows, startingAt: startRowID(in: rows))
        if !moved, leavesAtEnd { leave(direction, in: rows) }
    }

    /// The list keeps Tab to itself, so focus is moved on for it: to the streak card below, or by the window.
    /// With nothing else to take focus, as in the calendar, it goes round to the other end.
    private func leave(_ direction: SidebarHighlight.Direction, in rows: SidebarRows) {
        let stops = streakStore.cardFocusOrder.stops
        switch direction {
        case .next:
            if let first = stops.first { streakCardFocus = first } else { leaveDownwards(in: rows) }
        case .previous:
            highlight.forgetRow()
            let window = NSApp.keyWindow
            let list = window?.firstResponder
            window?.selectPreviousKeyView(nil)
            guard window?.firstResponder === list else { return }
            if let last = stops.last { streakCardFocus = last } else { highlight.wrapRound(.previous, in: rows) }
        }
    }

    func leaveStreakCard(_ direction: SidebarHighlight.Direction, in rows: SidebarRows) {
        switch direction {
        case .next:
            leaveDownwards(in: rows)
        case .previous:
            highlight.wrapRound(.previous, in: rows)
            isListFocused = true
        }
    }

    private func leaveDownwards(in rows: SidebarRows) {
        highlight.forgetRow()
        let window = NSApp.keyWindow
        let previous = window?.firstResponder
        window?.selectNextKeyView(nil)
        if window?.firstResponder === previous || window?.firstResponder is NSTableView {
            highlight.wrapRound(.next, in: rows)
            isListFocused = true
        }
    }
}

private extension KeyPress {
    var isTyping: Bool {
        let printable = CharacterSet.alphanumerics.union(.punctuationCharacters).union(.symbols)
        return modifiers.isDisjoint(with: [.command, .control])
            && characters.unicodeScalars.contains(where: printable.contains)
    }
}

extension KeyEquivalent {
    /// What Shift-Tab arrives as.
    static let backTab = KeyEquivalent("\u{19}")
}
