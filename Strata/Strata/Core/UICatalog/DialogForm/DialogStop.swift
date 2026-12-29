//
//  DialogStop.swift
//  Strata
//

import Foundation

/// Something Tab stops at in a dialog.
nonisolated protocol DialogStop: Hashable {}

nonisolated extension DialogStop {
    /// Where Tab goes, round and round, so it never leaves the dialog.
    func next(in stops: [Self], backwards: Bool = false) -> Self {
        guard let index = stops.firstIndex(of: self) else { return stops[0] }
        return stops[(index + (backwards ? stops.count - 1 : 1)) % stops.count]
    }
}
