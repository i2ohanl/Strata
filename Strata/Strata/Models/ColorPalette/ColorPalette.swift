//
//  ColorPalette.swift
//  Strata
//

import Foundation

/// The swatches available for any colour choice, in the order the picker
/// shows them. Each case is backed by a colour set of the same name in the
/// asset catalog's `Palette` folder.
///
/// What is stored is `hex`, not the case name, so a stored colour matching no
/// case is still a valid colour.
nonisolated enum ColorPalette: String, CaseIterable, Sendable {
    case mint = "#84e3c8"
    case seafoam = "#a8e6cf"
    case celery = "#dcedc1"
    case peach = "#ffd3b6"
    case salmon = "#ffaaa5"
    case rose = "#ff8b94"
    case coral = "#ff7480"

    /// What a new project starts with, and the fallback when a stored colour matches no swatch.
    static let defaultSwatch: ColorPalette = .mint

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
