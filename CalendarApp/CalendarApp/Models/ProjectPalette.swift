//
//  ProjectPalette.swift
//  CalendarApp
//

import Foundation

/// The seven swatches a project may be given, in the order the picker shows
/// them. Each case is backed by a colour set of the same name in the asset
/// catalog's `Palette` folder.
///
/// What is *stored* is `hex`, not the case name: a hex string is meaningful
/// to a future web shell or sync peer (§2, §3), whereas an asset name is only
/// meaningful to this shell. The palette is therefore a lookup from a stored
/// value to a swatch — a stored colour that matches no case is still a valid
/// colour, just not one of these seven.
nonisolated enum ProjectPalette: String, CaseIterable, Sendable {
    case mint = "#84e3c8"
    case seafoam = "#a8e6cf"
    case celery = "#dcedc1"
    case peach = "#ffd3b6"
    case salmon = "#ffaaa5"
    case rose = "#ff8b94"
    case coral = "#ff7480"

    /// What a new project starts with.
    static let defaultProject: ProjectPalette = .mint

    /// The stored form: lowercase `#rrggbb`.
    var hex: String { rawValue }

    /// The colour set's name in the asset catalog, namespaced by folder.
    var assetName: String {
        switch self {
        case .mint: "Palette/Mint"
        case .seafoam: "Palette/Seafoam"
        case .celery: "Palette/Celery"
        case .peach: "Palette/Peach"
        case .salmon: "Palette/Salmon"
        case .rose: "Palette/Rose"
        case .coral: "Palette/Coral"
        }
    }

    /// Case-insensitive match against a stored hex string.
    init?(hex: String) {
        self.init(rawValue: hex.lowercased())
    }
}
