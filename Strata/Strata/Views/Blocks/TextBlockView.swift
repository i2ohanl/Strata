//
//  TextBlockView.swift
//  Strata
//

import SwiftUI

/// A run of plain text (§4 — rich text is deferred). Read-only for now.
struct TextBlockView: View {
    let content: TextContent

    var body: some View {
        Text(content.text)
            .textSelection(.enabled)
    }
}
