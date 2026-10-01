//
//  SlashMenuRequest.swift
//  Strata
//

import SwiftUI

/// A field asking for the slash menu: its bounds, and what to show.
struct SlashMenuRequest {
    let bounds: Anchor<CGRect>
    let commands: [SlashCommand]
    let highlighted: SlashCommand
    let onChoose: (SlashCommand) -> Void
}
