//
//  TextBlockView.swift
//  Strata
//

import SwiftUI

struct TextBlockView<Field: View>: View {
    @ViewBuilder var field: Field

    var body: some View {
        field
    }
}
