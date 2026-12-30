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

private struct StreakDaysSlider: View {
    @Binding var daysPerWeek: Int
    let color: Color

    @FocusState private var isFocused: Bool

    private let thumb: CGFloat = 20
    private let track: CGFloat = 6
    private let notch: CGFloat = 4

    var body: some View {
        GeometryReader { proxy in
            let travel = proxy.size.width - thumb
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.streakReelTrack)
                    .frame(height: track)
                Capsule()
                    .fill(color)
                    .frame(width: thumb / 2 + travel * fraction(of: daysPerWeek), height: track)
                ForEach(StreakTarget.allowed, id: \.self) { days in
                    Circle()
                        .fill(.hoverHighlight)
                        .frame(width: notch, height: notch)
                        .offset(x: (thumb - notch) / 2 + travel * fraction(of: days))
                }
                Circle()
                    .fill(.onDarkFill)
                    .overlay(Circle().strokeBorder(.tint, lineWidth: isFocused ? 2 : 0))
                    .frame(width: thumb, height: thumb)
                    .offset(x: travel * fraction(of: daysPerWeek))
            }
            .frame(height: thumb)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                set(days(at: (value.location.x - thumb / 2) / travel))
            })
        }
        .frame(height: thumb)
        .focusable()
        .focused($isFocused)
        .focusEffectDisabled()
        .onKeyPress(keys: [.leftArrow, .rightArrow], phases: [.down, .repeat]) { press in
            set(daysPerWeek + (press.key == .rightArrow ? 1 : -1))
            return .handled
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Days a week")
        .accessibilityValue("\(daysPerWeek)")
        .accessibilityAdjustableAction { set(daysPerWeek + ($0 == .increment ? 1 : -1)) }
    }

    private var steps: CGFloat { CGFloat(StreakTarget.allowed.count - 1) }

    private func fraction(of days: Int) -> CGFloat {
        CGFloat(days - StreakTarget.allowed.lowerBound) / steps
    }

    private func days(at fraction: CGFloat) -> Int {
        StreakTarget.allowed.lowerBound + Int((fraction * steps).rounded())
    }

    private func set(_ days: Int) {
        let allowed = min(max(days, StreakTarget.allowed.lowerBound), StreakTarget.allowed.upperBound)
        guard allowed != daysPerWeek else { return }
        withAnimation(.snappy(duration: 0.15)) { daysPerWeek = allowed }
    }
}
