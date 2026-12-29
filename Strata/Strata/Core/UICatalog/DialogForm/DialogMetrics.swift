//
//  DialogMetrics.swift
//  Strata
//

import SwiftUI

/// Sizes shared by the create dialogs, so the band, the form and the column beside it line up.
nonisolated enum DialogMetrics {
    static let sideColumnWidth: CGFloat = 264
    static let bandHeight: CGFloat = 72
    /// From the side column to the title and the fields.
    static let formInset: CGFloat = 28
    static let trailingInset: CGFloat = 24
    static let cardShape = RoundedRectangle(cornerRadius: 16)
    /// Per level of areas, as in the sidebar.
    static let sidebarIndent: CGFloat = 16
}
