//
//  ProjectFilterCheckbox.swift
//  Strata
//

import SwiftUI

struct ProjectFilterCheckbox: View {
    let color: Color
    @Binding var isOn: Bool

    private let shape = RoundedRectangle(cornerRadius: 4)

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            shape
                .fill(isOn ? color : .clear)
                .overlay(shape.strokeBorder(color, lineWidth: 1.5))
                .overlay {
                    if isOn {
                        Image(systemName: "checkmark")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.onLightFill)
                    }
                }
                .frame(width: 14, height: 14)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .pointerStyle(.link)
        .help(isOn ? "Hide on calendar" : "Show on calendar")
        .accessibilityLabel("Show on calendar")
        .accessibilityValue(isOn ? "On" : "Off")
    }
}
