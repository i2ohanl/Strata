//
//  UndoOutcome.swift
//  Strata
//

import Foundation

struct UndoOutcome {
    let rewrittenParents: [Block]
    /// Put back or rewritten, as opposed to removed: where the caret can go.
    let restoredIDs: [UUID]
}
