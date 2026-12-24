//
//  ItemFieldLabel.swift
//  Strata
//

import SwiftUI

struct ItemFieldLabel: View {
    let text: String
    let width: CGFloat

    init(_ text: String, width: CGFloat = 84) {
        self.text = text
        self.width = width
    }

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .textCase(.uppercase)
            .foregroundStyle(.secondary)
            .frame(width: width, height: 31, alignment: .leading)
    }
}
