//
//  Header2BlockView.swift
//  Strata
//

import SwiftUI

/// A second-level heading, edited in place. The field comes from the list,
/// which wires its saving and focus; this view only sets it as a heading.
struct Header2BlockView<Field: View>: View {
    @ViewBuilder var field: Field

    var body: some View {
        field
            .font(.title2.weight(.semibold))
    }
}
