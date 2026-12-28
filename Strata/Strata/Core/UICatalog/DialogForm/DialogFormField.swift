//
//  DialogFormField.swift
//  Strata
//

import SwiftUI

/// A form field under its small label. `note` sits at the label's right, such as a character count.
struct DialogFormField<Content: View>: View {
    let label: String
    var note: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label)
                Spacer(minLength: 8)
                if let note { Text(note).monospacedDigit() }
            }
            .font(.system(size: 12))
            .foregroundStyle(.secondary)

            content
                .font(.system(size: 15))
                .frame(minHeight: 24, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
