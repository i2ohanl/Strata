//
//  ItemFieldLabel.swift
//  Strata
//

import SwiftUI

struct ItemFieldLabel: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .textCase(.uppercase)
            .foregroundStyle(.secondary)
            .frame(width: 84, height: 31, alignment: .leading)
    }
}
