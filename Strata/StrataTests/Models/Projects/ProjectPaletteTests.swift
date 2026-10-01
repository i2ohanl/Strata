//
//  ProjectPaletteTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct ProjectPaletteTests {

    @Test func hasTheSevenSwatchesInPickerOrder() {
        #expect(ProjectPalette.allCases.map(\.hex) ==
                ["#84e3c8", "#a8e6cf", "#dcedc1", "#ffd3b6", "#ffaaa5", "#ff8b94", "#ff7480"])
        #expect(ProjectPalette.defaultProject.hex == "#84e3c8")
    }

    @Test func looksUpStoredHexCaseInsensitively() {
        #expect(ProjectPalette(hex: "#FF7480") == .coral)
        #expect(ProjectPalette(hex: "#123456") == nil)
    }
}
