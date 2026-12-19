//
//  ProjectRow.swift
//  Strata
//

import SwiftUI

struct ProjectRow: View {
    let project: Block
    var isShownOnCalendar: Binding<Bool>?

    @State private var isHovered = false

    var body: some View {
        if case let .project(content) = project.payload {
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color(stored: content.color))
                    .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(.outline))
                    .frame(width: 10, height: 19)
                Text(content.title)
                    .lineLimit(1)
                Spacer(minLength: 0)
                if let isShownOnCalendar {
                    CalendarFilterCheckbox(
                        color: Color(stored: content.color),
                        state: isShownOnCalendar.wrappedValue ? .all : .none,
                        onSet: { isShownOnCalendar.wrappedValue = $0 })
                }
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 6)
            .background(isHovered ? Color.rowHoverHighlight : .clear, in: RoundedRectangle(cornerRadius: 6))
            .padding(.horizontal, -6)
            .padding(.vertical, -4)
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
            .pointerStyle(.link)
        }
    }
}
