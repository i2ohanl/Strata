//
//  CalendarDateField.swift
//  Strata
//

import SwiftUI

/// A date shown as "Sat 26 Sep" in a field-style box. Clicking it opens a
/// month calendar; picking a day closes it. The system picker speaks
/// `Date`, an instant, so it is handed midnight on the day and the day is
/// read back.
struct CalendarDateField: View {
    @Binding var date: CalendarDate

    @State private var isPicking = false

    var body: some View {
        Button {
            isPicking = true
        } label: {
            HStack(spacing: 6) {
                Text(UpcomingRail.format(date, "EEEdMMM"))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "calendar")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .fieldBox()
            .frame(width: 132)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Date")
        .popover(isPresented: $isPicking, arrowEdge: .bottom) {
            DatePicker("", selection: instant, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .padding(12)
        }
    }

    private var instant: Binding<Date> {
        Binding(get: { date.startOfDay() },
                set: { date = CalendarDate($0); isPicking = false })
    }
}
