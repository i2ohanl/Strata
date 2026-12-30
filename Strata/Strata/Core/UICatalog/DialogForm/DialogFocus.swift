//
//  DialogFocus.swift
//  Strata
//

import SwiftUI

extension View {
    /// Opens on the first of `stops`, moves Tab round them, and keeps the keyboard out of the window behind.
    /// `openField` is the field whose menu or pop-out is showing.
    func dialogFocus<Stop: DialogStop>(
        _ focus: FocusState<Stop?>.Binding, stops: [Stop], openField: Binding<Stop?>
    ) -> some View {
        modifier(DialogFocus(focus: focus, stops: stops, openField: openField))
    }
}

private struct DialogFocus<Stop: DialogStop>: ViewModifier {
    let focus: FocusState<Stop?>.Binding
    let stops: [Stop]
    @Binding var openField: Stop?
    @State private var previousStops: [Stop] = []

    func body(content: Content) -> some View {
        content
            .task { await holdFocus(at: stops[0]) }
            .onChange(of: stops) { old, _ in previousStops = old }
            .onChange(of: openField) { closed, open in
                if open == nil, let closed { focus.wrappedValue = closed.returning(to: stops, from: previousStops) }
            }
            .onChange(of: focus.wrappedValue) { old, new in
                // Losing focus would leave Tab to the window behind.
                guard new == nil, openField == nil else { return }
                let stop = old?.returning(to: stops, from: previousStops) ?? stops[0]
                Task { await holdFocus(at: stop) }
            }
            .onKeyPress(phases: [.down, .repeat], action: moveFocus)
    }

    /// Asks again for a moment: the window can hand the keyboard back to a button or row behind, as when a menu closes.
    private func holdFocus(at stop: Stop) async {
        for _ in 0..<10 {
            if focus.wrappedValue == nil, openField == nil { focus.wrappedValue = stop }
            try? await Task.sleep(for: .milliseconds(30))
        }
    }

    private func moveFocus(_ press: KeyPress) -> KeyPress.Result {
        guard openField == nil, press.key == .tab || press.key == .backTab else { return .ignored }
        let backwards = press.key == .backTab || press.modifiers.contains(.shift)
        focus.wrappedValue = (focus.wrappedValue ?? stops[0]).next(in: stops, backwards: backwards)
        return .handled
    }
}

/// Something Tab stops at in a dialog.
nonisolated protocol DialogStop: Hashable {}

nonisolated extension DialogStop {
    /// Where Tab goes, round and round, so it never leaves the dialog.
    func next(in stops: [Self], backwards: Bool = false) -> Self {
        guard let index = stops.firstIndex(of: self) else { return stops[0] }
        return stops[(index + (backwards ? stops.count - 1 : 1)) % stops.count]
    }

    /// Where the keyboard goes back to. A field swapped for another in its place gives way to that one.
    func returning(to stops: [Self], from previous: [Self]) -> Self {
        if stops.contains(self) { return self }
        guard previous.count == stops.count, let index = previous.firstIndex(of: self) else { return stops[0] }
        return stops[index]
    }
}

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

@MainActor
enum DialogCaret {
    /// Return leaves all of a field's text selected, so after a failed save the next key would wipe it.
    /// The selection comes back at no fixed moment, so this looks for it briefly.
    static func moveToEndAfterReturn() {
        Task {
            for _ in 0..<10 {
                if let editor = NSApp.keyWindow?.firstResponder as? NSTextView {
                    let length = (editor.string as NSString).length
                    if length > 0, editor.selectedRange() == NSRange(location: 0, length: length) {
                        editor.setSelectedRange(NSRange(location: length, length: 0))
                    }
                }
                try? await Task.sleep(for: .milliseconds(30))
            }
        }
    }
}
