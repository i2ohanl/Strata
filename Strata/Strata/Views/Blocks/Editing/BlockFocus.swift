//
//  BlockFocus.swift
//  Strata
//

import SwiftUI

/// The list's way of moving focus between blocks: which field has it, and a
/// pending request for a field to take it with the caret at a given place.
/// A click places the caret itself; this is for focus moved by the keyboard
/// or by the list, where nothing else would.
struct BlockFocus {
    var focused: FocusState<UUID?>.Binding
    var caret: Binding<CaretRequest?>
}
