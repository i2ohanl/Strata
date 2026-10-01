//
//  FocusedValues+PageUndo.swift
//  Strata
//

import SwiftUI

extension FocusedValues {
    /// The open project page's undo and redo, or `nil` when there isn't one
    /// — or when something else, such as a dialog, has the keyboard.
    @Entry var pageUndo: PageUndo? = nil
}
