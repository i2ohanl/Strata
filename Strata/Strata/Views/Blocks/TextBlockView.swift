//
//  TextBlockView.swift
//  Strata
//

import SwiftUI

/// A run of plain text (§4 — rich text is deferred), edited in place. The
/// field comes from the list, which wires its saving and focus.
struct TextBlockView<Field: View>: View {
    @ViewBuilder var field: Field

    var body: some View {
        field
    }
}
