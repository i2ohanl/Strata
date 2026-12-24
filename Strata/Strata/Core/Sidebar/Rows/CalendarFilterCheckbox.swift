//
//  CalendarFilterCheckbox.swift
//  Strata
//

import SwiftUI

struct CalendarFilterCheckbox: View {
    let color: Color
    let state: CalendarFilterState
    var onSet: (_ shown: Bool) -> Void

    private let shape = RoundedRectangle(cornerRadius: 4)

    var body: some View {
        Button {
            onSet(state.showsAfterClick)
        } label: {
            shape
                .fill(state == .none ? .clear : color)
                .overlay(shape.strokeBorder(color, lineWidth: 1.5))
                .overlay {
                    if state != .none {
                        Image(systemName: state == .all ? "checkmark" : "minus")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.onLightFill)
                    }
                }
                .frame(width: 14, height: 14)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .pointerStyle(.link)
        .help(state.showsAfterClick ? "Show on calendar" : "Hide on calendar")
        .accessibilityLabel("Show on calendar")
        .accessibilityValue(accessibilityValue)
    }

    private var accessibilityValue: String {
        switch state {
        case .all: "On"
        case .some: "Mixed"
        case .none: "Off"
        }
    }
}
