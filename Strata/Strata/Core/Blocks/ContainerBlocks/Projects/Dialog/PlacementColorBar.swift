//
//  PlacementColorBar.swift
//  Strata
//

import SwiftUI

/// A project's mark in the dialog, as wide as `SidebarChevron` so names line up. Drawn in the foreground style.
struct PlacementColorBar: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 2)
            .frame(width: 3, height: 15)
            .frame(width: 10)
    }
}
