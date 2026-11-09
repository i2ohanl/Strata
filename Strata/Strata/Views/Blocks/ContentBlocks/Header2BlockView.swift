//
//  Header2BlockView.swift
//  Strata
//

import SwiftUI

struct Header2BlockView<Field: View>: View {
    @ViewBuilder var field: Field

    var body: some View {
        field
            .font(.title2.weight(.semibold))
    }
}
