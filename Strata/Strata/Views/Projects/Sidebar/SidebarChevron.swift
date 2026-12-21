//
//  SidebarChevron.swift
//  Strata
//

import SwiftUI

/// As wide as `ProjectRow`'s colour bar, so names line up.
struct SidebarChevron: View {
    let isExpanded: Bool

    var body: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(.secondary)
            .rotationEffect(.degrees(isExpanded ? 90 : 0))
            .frame(width: 10, height: 19)
    }
}
