//
//  CalendarItemHover.swift
//  Strata
//

import Foundation
import Observation

/// Shared by every piece a block is drawn as, so a multi-day item highlights on all its days at once.
@Observable
final class CalendarItemHover {
    private(set) var blockID: UUID?

    func isHovered(_ id: UUID) -> Bool {
        blockID == id
    }

    func setHovered(_ isInside: Bool, _ id: UUID) {
        if isInside {
            blockID = id
        } else if blockID == id {
            blockID = nil
        }
    }
}
