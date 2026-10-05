//
//  ItemFieldLabel.swift
//  Strata
//

import SwiftUI

/// The label at the left of a row in the item dialog, in the same small
/// caps as the project dialog's field labels. As tall as a field, so it
/// lines up with the first one beside it.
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
