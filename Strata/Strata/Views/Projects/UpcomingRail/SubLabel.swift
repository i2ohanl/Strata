//
//  SubLabel.swift
//  Strata
//

import SwiftUI

struct SubLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .foregroundStyle(.tertiary)
            .padding(.top, 4)
    }
}
