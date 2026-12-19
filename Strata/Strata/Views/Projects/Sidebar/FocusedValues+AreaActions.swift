//
//  FocusedValues+AreaActions.swift
//  Strata
//

import SwiftUI

/// Each is `nil` when it would change nothing.
struct AreaActions {
    var open: (() -> Void)?
    var close: (() -> Void)?
    var openAll: (() -> Void)?
    var closeAll: (() -> Void)?
}

extension FocusedValues {
    /// `nil` while a dialog is open or an area is being named.
    @Entry var areaActions: AreaActions? = nil
}
