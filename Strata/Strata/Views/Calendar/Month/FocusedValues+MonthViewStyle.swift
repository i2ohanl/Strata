//
//  FocusedValues+MonthViewStyle.swift
//  Strata
//

import SwiftUI

extension FocusedValues {
    /// `nil` outside the month view, or while a dialog is open.
    @Entry var monthViewStyle: Binding<MonthViewStyle>? = nil
}
