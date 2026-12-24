//
//  GroupHeader.swift
//  Strata
//

import SwiftUI

struct GroupHeader: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                Spacer()
                Text(detail)
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
            Divider()
        }
        .padding(.bottom, 2)
    }
}
