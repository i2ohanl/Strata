//
//  SlashMenuRequest.swift
//  Strata
//

import SwiftUI

struct SlashMenuRequest {
    let bounds: Anchor<CGRect>
    let commands: [SlashCommand]
    let highlighted: SlashCommand
    let onChoose: (SlashCommand) -> Void
}
