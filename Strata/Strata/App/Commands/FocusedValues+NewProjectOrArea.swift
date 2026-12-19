//
//  FocusedValues+NewProjectOrArea.swift
//  Strata
//

import SwiftUI

extension FocusedValues {
    /// `nil` while a dialog is open.
    @Entry var newProjectOrArea: (() -> Void)? = nil
}
