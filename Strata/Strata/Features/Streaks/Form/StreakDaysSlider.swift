//
//  StreakDaysSlider.swift
//  Strata
//

import SwiftUI

struct StreakDaysSlider: View {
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
