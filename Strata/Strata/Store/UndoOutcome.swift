//
//  UndoOutcome.swift
//  Strata
//

import Foundation

/// What an undo or redo did, for whoever shows the result.
struct UndoOutcome {
    /// The parents whose `children` were rewritten, as written.
    let parents: [Block]
    /// The blocks that were put back or rewritten, as opposed to removed —
    /// where the caret can go.
    let restored: [UUID]
}
