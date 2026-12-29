//
//  View+DialogFocus.swift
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
