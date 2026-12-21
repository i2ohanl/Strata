//
//  StreakBadge.swift
//  Strata
//

import SwiftUI

struct StreakBadge: View {
    let icon: StreakIcon
    let color: StreakColor
    let size: CGFloat

    var body: some View {
        Circle()
            .fill(Color(stored: color.badge))
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: icon.symbolName)
                    .resizable()
                    .scaledToFit()
                    .fontWeight(.semibold)
                    .foregroundStyle(.onDarkFill)
                    .frame(width: size * 0.56, height: size * 0.56)
            }
            .accessibilityHidden(true)
    }
}
