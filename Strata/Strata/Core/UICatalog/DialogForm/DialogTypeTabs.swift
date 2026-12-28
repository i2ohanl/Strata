//
//  DialogTypeTabs.swift
//  Strata
//

import SwiftUI

/// The kinds of thing a dialog can create: one stop for Tab, with the arrows switching. Cmd-1 picks the first, Cmd-2 the second, and so on.
struct DialogTypeTabs<Tab: Hashable, Stop: Hashable>: View {
    let tabs: [Tab]
    @Binding var selection: Tab
    let label: (Tab) -> String
    let stop: Stop
    let focus: FocusState<Stop?>.Binding

    private static var trackInset: CGFloat { 3 }
    /// Follows the curve of the track around it.
    private let tabShape = RoundedRectangle(cornerRadius: 7)

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Array(tabs.enumerated()), id: \.element) { index, tab in
                let isSelected = tab == selection
                Button {
                    selection = tab
                } label: {
                    HStack(spacing: 7) {
                        Text(label(tab))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(isSelected ? .primary : .secondary)
                        Text("⌘\(index + 1)")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 4)
                            .frame(minHeight: 16)
                            .background(.keyCap, in: RoundedRectangle(cornerRadius: 5))
                            .accessibilityHidden(true)
                    }
                    .padding(.leading, 12)
                    .padding(.trailing, 8)
                    .padding(.vertical, 7)
                    .background(isSelected ? .selectedTab : .clear, in: tabShape)
                    .contentShape(tabShape)
                }
                .buttonStyle(.plain)
                .focusable(false)
                .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(Self.trackInset)
        .background(.tabTrack, in: RoundedRectangle.standardBox)
        .overlay {
            if focus.wrappedValue == stop {
                RoundedRectangle.standardBox.strokeBorder(.tint, lineWidth: 1.5)
            }
        }
        .dialogKeyStop(stop, focus: focus, keys: [.leftArrow, .rightArrow]) { key in
            step(by: key == .rightArrow ? 1 : -1)
        }
    }

    private func step(by offset: Int) {
        guard let index = tabs.firstIndex(of: selection), tabs.indices.contains(index + offset) else { return }
        selection = tabs[index + offset]
    }
}
