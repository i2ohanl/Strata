//
//  SubLabel.swift
//  Strata
//

import SwiftUI

/// A small caption inside a group: a month under Later.
struct SubLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .foregroundStyle(.tertiary)
            .padding(.top, 4)
    }
}
