//
//  ColorPalette.swift
//  Strata
//

import Foundation

/// What is stored is `hex`, not the case name, so a stored colour matching no case is still valid.
nonisolated enum ColorPalette: String, CaseIterable, Sendable {
    case mint = "#84e3c8"
    case seafoam = "#a8e6cf"
    case celery = "#dcedc1"
    case peach = "#ffd3b6"
    case salmon = "#ffaaa5"
    case rose = "#ff8b94"
    case coral = "#ff7480"
    case lemon = "#ffe48a"
    case tangerine = "#ffb26b"
    case aqua = "#7ddcec"
    case sky = "#8cc4ff"
    case periwinkle = "#a3aefc"
    case lavender = "#cdb0ff"
    case orchid = "#f5a8de"

    static let defaultSwatch: ColorPalette = .mint

    var hex: String { rawValue }

    /// Taken from the case, so a new colour brings its own.
    var name: String { String(describing: self).capitalized }

    var assetName: String {
        switch self {
        case .mint: "Palette/Mint"
        case .seafoam: "Palette/Seafoam"
        case .celery: "Palette/Celery"
        case .peach: "Palette/Peach"
        case .salmon: "Palette/Salmon"
        case .rose: "Palette/Rose"
        case .coral: "Palette/Coral"
        case .lemon: "Palette/Lemon"
        case .tangerine: "Palette/Tangerine"
        case .aqua: "Palette/Aqua"
        case .sky: "Palette/Sky"
        case .periwinkle: "Palette/Periwinkle"
        case .lavender: "Palette/Lavender"
        case .orchid: "Palette/Orchid"
        }
    }

    init?(hex: String) {
        self.init(rawValue: hex.lowercased())
    }
}
