//
//  ProjectBlocksPane.swift
//  Strata
//

import SwiftUI

struct ProjectBlocksPane: View {
    let blocks: [Block]
    var actions: BlockEditActions
    @Binding var caretRequest: CaretRequest?
    var releaseFocusToken = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("PAGE")
                    .font(.caption.weight(.bold))
                    .tracking(1)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 12)
                    .padding(.leading, BlockGutter.width)

                BlockList(blocks: blocks, actions: actions, caretRequest: $caretRequest,
                          releaseFocusToken: releaseFocusToken)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // The handle gutter hangs into the leading padding, so text still starts 24pt in, level with the header.
            .padding(.leading, 24 - BlockGutter.width)
            .padding(.trailing, 24)
            .padding(.vertical, 16)
        }
    }
}
