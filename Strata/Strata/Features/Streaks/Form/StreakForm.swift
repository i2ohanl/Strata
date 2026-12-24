//
//  StreakForm.swift
//  Strata
//

import SwiftUI

/// The popover that defines a streak, new or existing.
struct StreakForm: View {
    struct Draft {
        var name = ""
        var icon = StreakCatalog.icons[0]
        var color = StreakCatalog.colors[0]
        var daysPerWeek = 3
    }

    private let isEditing: Bool
    private let onCancel: () -> Void
    private let onSave: (Draft) throws -> Void

    @State private var draft: Draft
    @State private var error: String?
    @FocusState private var isNameFocused: Bool

    init(onCancel: @escaping () -> Void, onSave: @escaping (Draft) throws -> Void) {
        isEditing = false
        self.onCancel = onCancel
        self.onSave = onSave
        _draft = State(initialValue: Draft())
    }

    init(editing streak: Streak, today: CalendarDate,
         onCancel: @escaping () -> Void, onSave: @escaping (Draft) throws -> Void) {
        isEditing = true
        self.onCancel = onCancel
        self.onSave = onSave
        _draft = State(initialValue: Draft(
            name: streak.name, icon: streak.icon, color: streak.color, daysPerWeek: streak.target.value(on: today)))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                StreakReel("Icon", items: StreakCatalog.icons, selection: $draft.icon, itemName: \.name.capitalized) { icon in
                    Image(systemName: icon.symbolName)
                        .resizable()
                        .scaledToFit()
                        .padding(13)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(.fieldFill, in: Circle())
                }
                Spacer()
                StreakBadge(icon: draft.icon, color: draft.color, size: 100)
                Spacer()
                StreakReel("Colour", items: StreakCatalog.colors, selection: $draft.color, itemName: \.name.capitalized) { color in
                    Circle().fill(Color(stored: color.badge))
                }
            }

            TextField("Name", text: $draft.name)
                .multilineTextAlignment(.center)
                .focused($isNameFocused)
                .dialogField(focused: isNameFocused)

            VStack(alignment: .leading, spacing: 8) {
                Text(draft.daysPerWeek == 1 ? "1 day a week" : "\(draft.daysPerWeek) days a week")
                StreakDaysSlider(daysPerWeek: $draft.daysPerWeek, color: Color(stored: draft.color.badge))
            }

            if let error {
                Text(error)
                    .font(.callout)
                    .foregroundStyle(.danger)
            }

            HStack {
                HelpMark()
                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                    .buttonStyle(HoverButtonStyle())
                Button(isEditing ? "Save" : "Create streak", action: save)
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(HoverButtonStyle(prominent: true))
                    .disabled(draft.name.trimmed.isEmpty)
            }
        }
        .padding(16)
        .frame(width: 312)
        .onAppear { isNameFocused = true }
    }

    private func save() {
        do {
            try onSave(draft)
        } catch {
            self.error = error.localizedDescription
        }
    }
}
