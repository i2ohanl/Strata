//
//  DialogProblem.swift
//  Strata
//

import SwiftUI

/// What is wrong with a field, or with saving. Nothing while there is no message.
struct DialogProblem: View {
    let message: String?

    init(_ message: String?) { self.message = message }

    var body: some View {
        if let message {
            Label(message, systemImage: "exclamationmark.circle")
                .labelIconToTitleSpacing(6)
                .font(.system(size: 13))
                .foregroundStyle(.danger)
                .lineLimit(2)
        }
    }
}
