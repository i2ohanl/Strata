//
//  View+DialogKeyStop.swift
//  Strata
//

import SwiftUI

extension View {
    /// A stop for Tab whatever macOS's Keyboard navigation setting is; buttons and menus are skipped while it's off.
    func dialogKeyStop<Stop: Hashable>(
        _ stop: Stop, focus: FocusState<Stop?>.Binding, keys: Set<KeyEquivalent>,
        action: @escaping (KeyEquivalent) -> Void
    ) -> some View {
        focusable()
            .focused(focus, equals: stop)
            .focusEffectDisabled()
            .onKeyPress(keys: keys, phases: .down) { press in
                action(press.key)
                return .handled
            }
    }
}
