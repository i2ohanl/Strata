//
//  View+StreakCardControl.swift
//  Strata
//

import SwiftUI

extension View {
    /// Clickable, and a stop for the keyboard, with Space or Return doing the same as a click.
    func streakCardControl(
        _ stop: StreakCardFocus, focus: FocusState<StreakCardFocus?>.Binding, action: @escaping () -> Void
    ) -> some View {
        modifier(StreakCardControl(stop: stop, focus: focus, action: action))
    }
}

private struct StreakCardControl: ViewModifier {
    let stop: StreakCardFocus
    let focus: FocusState<StreakCardFocus?>.Binding
    let action: () -> Void

    @State private var isHovered = false
    /// Off after a click, so the border only follows the keyboard.
    @State private var showsFocus = false

    private var isFocused: Bool { focus.wrappedValue == stop }

    private var isHandlingClick: Bool {
        [.leftMouseDown, .leftMouseUp].contains(NSApp.currentEvent?.type)
    }

    func body(content: Content) -> some View {
        content
            .sidebarRowBox(isHovered: isHovered, isHighlighted: isFocused && showsFocus)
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
            .onKeyPress(keys: [.space, .return], phases: .down) { _ in
                showsFocus = true
                action()
                return .handled
            }
    }
}
