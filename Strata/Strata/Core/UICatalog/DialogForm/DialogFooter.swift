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
    /// With a stop, there is a Delete button at the left.
    var deleteStop: Stop?
    var onDelete: () -> Void = {}

    var body: some View {
        HStack(spacing: 6) {
            if let deleteStop {
                Button("Delete", action: onDelete)
                    .buttonStyle(DialogButtonStyle(role: .delete))
                    .focusable(false)
                    .dialogFocusRing(focus.wrappedValue == deleteStop)
                    .dialogKeyStop(deleteStop, focus: focus, keys: [.space, .return]) { _ in onDelete() }
                    // Lines its text up with the fields above.
                    .padding(.leading, -DialogButtonStyle.quietInset)
            }
            Spacer(minLength: 0)
            Button("Cancel", action: onCancel)
                .keyboardShortcut(cancelsOnEscape ? .cancelAction : nil)
                .buttonStyle(DialogButtonStyle(role: .cancel))
                .focusable(false)
                .dialogFocusRing(focus.wrappedValue == cancelStop)
                .dialogKeyStop(cancelStop, focus: focus, keys: [.space, .return]) { _ in onCancel() }
            Button(confirmTitle, action: onConfirm)
                .keyboardShortcut(takesReturnItself ? nil : confirmShortcut)
                .buttonStyle(DialogButtonStyle(role: .confirm, isDimmed: !canConfirm))
                .focusable(false)
                .dialogFocusRing(focus.wrappedValue == confirmStop)
                .dialogKeyStop(confirmStop, focus: focus, keys: [.space]) { _ in onConfirm() }
        }
    }
    private var takesReturnItself: Bool {
        guard let focused = focus.wrappedValue else { return false }
        return focused == cancelStop || focused == deleteStop
    }
}

extension View {
    func dialogFocusRing(_ isFocused: Bool) -> some View {
        overlay {
            if isFocused {
                RoundedRectangle(cornerRadius: 14).strokeBorder(.tint, lineWidth: 2).padding(-4)
            }
        }
    }
}

struct DialogButtonStyle: ButtonStyle {
    enum Role {
        case confirm, cancel
        /// Quiet, as it asks before deleting.
        case delete
        case confirmDelete, keep

        var isQuiet: Bool { self == .cancel || self == .delete || self == .keep }
    }

    static let quietInset: CGFloat = 12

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
                .font(.system(size: 13, weight: role.isQuiet ? .regular : .semibold))
                .foregroundStyle(ink)
                .padding(.horizontal, role.isQuiet ? DialogButtonStyle.quietInset : 14)
                .frame(height: 32)
                .background(shape.fill(configuration.isPressed ? .pressShade : .clear))
                .background(shape.fill(isHovered && role.isQuiet ? .hoverHighlight : .clear))
                .background(fill, in: shape)
                .contentShape(shape)
                .onHover { isHovered = $0 }
        }

        private var fill: Color {
            switch role {
            case .confirm: isDimmed ? .confirmButtonDisabled : .confirmButton
            case .confirmDelete: .danger
            case .cancel, .delete, .keep: .clear
            }
        }

        private var ink: AnyShapeStyle {
            switch role {
            case .confirm where !isDimmed: AnyShapeStyle(.onLightFill)
            case .confirm, .cancel: AnyShapeStyle(.secondary)
            case .keep: AnyShapeStyle(.primary)
            case .delete: AnyShapeStyle(.danger)
            case .confirmDelete: AnyShapeStyle(Color.danger.onFill)
            }
        }
    }
}
