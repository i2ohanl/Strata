//
//  FocusedValues+NewItem.swift
//  Strata
//

import SwiftUI

extension FocusedValues {
    /// `nil` while a dialog is open or there is no project to put an item in.
    @Entry var newItem: (() -> Void)? = nil
}
