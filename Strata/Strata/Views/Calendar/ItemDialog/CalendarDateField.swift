//
//  CalendarDateField.swift
//  Strata
//

import SwiftUI

/// The system picker speaks `Date`, so it is handed midnight on the day and the day is read back.
struct CalendarDateField: View {
    @Binding var date: CalendarDate
    /// `nil` fills what the row leaves.
    var width: CGFloat? = 132

    @State private var isPicking = false

    var body: some View {
        Button {
            isPicking = true
        } label: {
            HStack(spacing: 6) {
                Text(date.formatted("EEEdMMM"))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "calendar")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .fieldBox()
            .frame(width: width)
            .frame(maxWidth: width == nil ? .infinity : nil)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Date")
        .popover(isPresented: $isPicking, arrowEdge: .bottom) {
            DatePicker("", selection: midnightDate, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .padding(12)
        }
    }

    private var midnightDate: Binding<Date> {
        Binding(get: { date.startOfDay() },
                set: { date = CalendarDate($0); isPicking = false })
    }
}
