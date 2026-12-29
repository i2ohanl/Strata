//
//  ProjectDialogFocus.swift
//  Strata
//

import Foundation

/// Everything Tab stops at in the New Project dialog.
nonisolated enum ProjectDialogFocus: DialogStop {
    case tabs, title, area, newAreaName, color, description, cancel, create

    static func projectStops(isNamingArea: Bool) -> [Self] {
        [.title, isNamingArea ? .newAreaName : .area, .color, .description, .cancel, .create, .tabs]
    }

    static let areaStops: [Self] = [.title, .area, .cancel, .create, .tabs]
}
