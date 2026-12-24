//
//  CaretExit.swift
//  Strata
//

import SwiftUI

/// By line carries its screen x, so the caret lands at the same place in the next block.
enum CaretExit {
    case up(x: CGFloat)
    case down(x: CGFloat)
    case left
    case right
}
