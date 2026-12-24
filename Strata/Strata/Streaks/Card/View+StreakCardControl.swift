//
//  View+StreakCardControl.swift
//  Strata
//

import SwiftUI

extension View {
    /// Clickable, and a stop for the keyboard, with Space or Return doing the same as a click.
    /// With `onHighlightChange`, the caller draws the keyboard highlight itself.
    func streakCardControl(
        _ stop: StreakCardFocus, focus: FocusState<StreakCardFocus?>.Binding,
        onHighlightChange: ((Bool) -> Void)? = nil, action: @escaping () -> Void
    ) -> some View {
        modifier(StreakCardControl(stop: stop, focus: focus, onHighlightChange: onHighlightChange, action: action))
    }
}

private struct StreakCardControl: ViewModifier {
    let stop: StreakCardFocus
    let focus: FocusState<StreakCardFocus?>.Binding
    let onHighlightChange: ((Bool) -> Void)?
    let action: () -> Void

    @State private var isHovered = false
    /// Off after a click, so the border only follows the keyboard.
    @State private var showsFocus = false

    private var isFocused: Bool { focus.wrappedValue == stop }

    private var isHighlighted: Bool { isFocused && showsFocus }

    private var isHandlingClick: Bool {
        [.leftMouseDown, .leftMouseUp].contains(NSApp.currentEvent?.type)
    }

    func body(content: Content) -> some View {
        content
            .sidebarRowBox(isHovered: isHovered, isHighlighted: isHighlighted && onHighlightChange == nil)
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
            .pointerStyle(.link)
            .onTapGesture {
                showsFocus = false
                action()
            }
            .focusable()
            .focused(focus, equals: stop)
            .focusEffectDisabled()
            .onChange(of: isFocused) { _, focused in
                showsFocus = focused && !isHandlingClick
            }
            .onChange(of: isHighlighted, initial: true) { _, highlighted in
                onHighlightChange?(highlighted)
            }
            .onKeyPress(keys: [.space, .return], phases: .down) { _ in
                showsFocus = true
                action()
                return .handled
            }
    }
}
