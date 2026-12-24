//
//  NowLine.swift
//  Strata
//

import SwiftUI

struct NowLine: View {
    let time: ClockTime
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Rectangle().fill(color).frame(width: 12, height: 1.5)
            Text(time.description)
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(color)
            Rectangle().fill(color).frame(height: 1.5)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Now, \(time.description)")
    }
}
