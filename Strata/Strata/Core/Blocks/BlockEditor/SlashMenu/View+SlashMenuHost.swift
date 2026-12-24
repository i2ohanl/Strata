//
//  View+SlashMenuHost.swift
//  Strata
//

import SwiftUI

extension View {
    func slashMenuHost() -> some View {
        overlayPreferenceValue(SlashMenuPreference.self, alignment: .topLeading) { request in
            GeometryReader { proxy in
                if let request {
                    let field = proxy[request.bounds]
                    SlashMenu(commands: request.commands,
                              highlighted: request.highlighted,
                              onChoose: request.onChoose)
                        .fixedSize()
                        .offset(x: field.minX, y: field.maxY + 4)
                }
            }
        }
    }
}
