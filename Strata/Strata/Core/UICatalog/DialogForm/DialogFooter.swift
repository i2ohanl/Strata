//
//  DialogFooter.swift
//  Strata
//

import SwiftUI

struct DialogFooter<Stop: Hashable>: View {
    let confirmTitle: String
    /// Only dims the button: confirming still runs, so the form can point at what is missing.
    let canConfirm: Bool
    /// Return, unless the focused field takes Return itself.
    var confirmShortcut = KeyboardShortcut.defaultAction
    /// Off while Escape means something else, such as closing a field.
    var cancelsOnEscape = true
    let cancelStop: Stop
    let confirmStop: Stop
    let focus: FocusState<Stop?>.Binding
    var onCancel: () -> Void
    var onConfirm: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Spacer(minLength: 0)
            Button("Cancel", action: onCancel)
                .keyboardShortcut(cancelsOnEscape ? .cancelAction : nil)
                .buttonStyle(DialogButtonStyle(role: .cancel))
                .focusable(false)
                .dialogFocusRing(focus.wrappedValue == cancelStop)
                .dialogKeyStop(cancelStop, focus: focus, keys: [.space, .return]) { _ in onCancel() }
            Button(confirmTitle, action: onConfirm)
                .keyboardShortcut(focus.wrappedValue == cancelStop ? nil : confirmShortcut)
                .buttonStyle(DialogButtonStyle(role: .confirm, isDimmed: !canConfirm))
                .focusable(false)
                .dialogFocusRing(focus.wrappedValue == confirmStop)
                .dialogKeyStop(confirmStop, focus: focus, keys: [.space]) { _ in onConfirm() }
        }
    }
}

private extension View {
    func dialogFocusRing(_ isFocused: Bool) -> some View {
        overlay {
            if isFocused {
                RoundedRectangle(cornerRadius: 14).strokeBorder(.tint, lineWidth: 2).padding(-4)
            }
        }
    }
}

private struct DialogButtonStyle: ButtonStyle {
    enum Role { case confirm, cancel }

    let role: Role
    var isDimmed = false

    func makeBody(configuration: Configuration) -> some View {
        DialogButton(configuration: configuration, role: role, isDimmed: isDimmed)
    }

    private struct DialogButton: View {
        let configuration: Configuration
        let role: Role
        let isDimmed: Bool

        @State private var isHovered = false

        private let shape = RoundedRectangle.standardBox

        var body: some View {
            configuration.label
                .lineLimit(1)
                .fixedSize()
                .font(.system(size: 13, weight: role == .confirm ? .semibold : .regular))
                .foregroundStyle(ink)
                .padding(.horizontal, role == .confirm ? 14 : 12)
                .frame(height: 32)
                .background(shape.fill(configuration.isPressed ? .pressShade : .clear))
                .background(shape.fill(isHovered && role == .cancel ? .hoverHighlight : .clear))
                .background(fill, in: shape)
                .contentShape(shape)
                .onHover { isHovered = $0 }
        }

        private var fill: Color {
            switch role {
            case .confirm: isDimmed ? .confirmButtonDisabled : .confirmButton
            case .cancel: .clear
            }
        }

        private var ink: AnyShapeStyle {
            role == .confirm && !isDimmed ? AnyShapeStyle(.onLightFill) : AnyShapeStyle(.secondary)
        }
    }
}
