//
//  BlockGutter.swift
//  Strata
//

import SwiftUI

/// The strip left of every block that holds its handle.
enum BlockGutter {
    static let handleWidth: CGFloat = 14
    static let spacing: CGFloat = 4

    /// How far the gutter pushes content right. A list pulls its leading
    /// padding in by this much, so block text lines up with everything else
    /// on the page and the handle hangs in the margin.
    static var width: CGFloat { handleWidth + spacing }
}
