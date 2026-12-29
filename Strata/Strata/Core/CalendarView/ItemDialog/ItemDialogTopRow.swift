//
//  ItemDialogTopRow.swift
//  Strata
//

import SwiftUI

/// The type tabs, and an event's Timed switch. An item being edited keeps its type.
struct ItemDialogTopRow: View {
    @Binding var draft: CalendarItemDraft
    var isEditing = false
    let projectColor: Color
    let focus: FocusState<ItemDialogFocus?>.Binding

    var body: some View {
        HStack {
            if isEditing {
                Text(draft.type.label)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 3)
            } else {
                DialogTypeTabs(tabs: CalendarItemDraft.ItemType.allCases, selection: $draft.type, label: \.label,
                               stop: .tabs, focus: focus)
            }
            Spacer()
            if draft.type == .event {
                DialogSwitch(label: "Timed", isOn: $draft.isTimed, tint: projectColor, stop: .timed, focus: focus)
            }
        }
        .frame(height: DialogMetrics.topRowHeight)
        .onChange(of: draft.type) {
            if focus.wrappedValue != .tabs { focus.wrappedValue = .title }
        }
    }
}

private struct DialogSwitch<Stop: Hashable>: View {
    let label: String
    @Binding var isOn: Bool
    let tint: Color
    let stop: Stop
    let focus: FocusState<Stop?>.Binding

    var body: some View {
        Toggle(label, isOn: $isOn)
            .toggleStyle(.switch)
            .controlSize(.small)
            .tint(tint)
            .font(.system(size: 13))
            .foregroundStyle(.secondary)
            .fixedSize()
            .focusable(false)
            .dialogFieldFocus(focus.wrappedValue == stop)
            .dialogKeyStop(stop, focus: focus, keys: [.space]) { _ in isOn.toggle() }
    }
}
