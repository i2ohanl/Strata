//
//  Header2BlockView.swift
//  Strata
//

import SwiftUI

/// A second-level heading. Read-only for now.
struct Header2BlockView: View {
    let content: Header2Content

    var body: some View {
        Text(content.text)
            .font(.title2.weight(.semibold))
            .textSelection(.enabled)
    }
}
