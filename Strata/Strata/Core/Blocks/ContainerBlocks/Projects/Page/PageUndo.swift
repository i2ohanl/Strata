//
//  PageUndo.swift
//  Strata
//

import Foundation

/// The page does the work, not the menu: only the page knows to save typing first and then show the result.
struct PageUndo {
    var canUndo: Bool
    var canRedo: Bool
    var undo: () -> Void
    var redo: () -> Void
}
