//
//  PageUndo.swift
//  Strata
//

import Foundation

/// What a project page offers the Edit menu: whether there is anything to
/// undo or redo, and how to do it. The page does the work, not the menu,
/// because only the page knows how to save what's being typed first and
/// then show the result.
struct PageUndo {
    var canUndo: Bool
    var canRedo: Bool
    var undo: () -> Void
    var redo: () -> Void
}
