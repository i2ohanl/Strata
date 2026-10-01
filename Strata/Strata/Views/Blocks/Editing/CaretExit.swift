//
//  CaretExit.swift
//  Strata
//

import SwiftUI

/// The caret leaving a field by an arrow key: by line, carrying its screen
/// x so it can land at the same place in the next block; or by character.
enum CaretExit {
    case up(x: CGFloat)
    case down(x: CGFloat)
    case left
    case right
}
