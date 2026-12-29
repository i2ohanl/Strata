//
//  DialogButtonStyle.swift
//  Strata
//

import SwiftUI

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
