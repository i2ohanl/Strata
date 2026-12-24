//
//  FocusedValues+PageUndo.swift
//  Strata
//

import SwiftUI

extension FocusedValues {
    /// `nil` when there is no page, or something else such as a dialog has the keyboard.
    @Entry var pageUndo: PageUndo? = nil
}
