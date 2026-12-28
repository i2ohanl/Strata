//
//  ProjectDialogFocus.swift
//  Strata
//

import Foundation

/// Everything Tab stops at in the New Project dialog.
nonisolated enum ProjectDialogFocus: Hashable {
    case tabs, title, area, newAreaName, color, description, cancel, create

    static func projectStops(isNamingArea: Bool) -> [Self] {
        [.title, isNamingArea ? .newAreaName : .area, .color, .description, .cancel, .create, .tabs]
    }

    static let areaStops: [Self] = [.title, .area, .cancel, .create, .tabs]

    /// Where Tab goes, round and round, so it never leaves the dialog.
    func next(in stops: [Self], backwards: Bool = false) -> Self {
        guard let index = stops.firstIndex(of: self) else { return stops[0] }
        return stops[(index + (backwards ? stops.count - 1 : 1)) % stops.count]
    }
}
