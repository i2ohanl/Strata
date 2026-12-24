//
//  BlockFocus.swift
//  Strata
//

import SwiftUI

struct BlockFocus {
    var focused: FocusState<UUID?>.Binding
    var caret: Binding<CaretRequest?>
}
