//
//  ColorPaletteTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct ColorPaletteTests {

    @Test func hasTheSwatchesInPickerOrder() {
        #expect(ColorPalette.allCases.map(\.hex) ==
                ["#84e3c8", "#a8e6cf", "#dcedc1", "#ffd3b6", "#ffaaa5", "#ff8b94", "#ff7480",
                 "#ffe48a", "#ffb26b", "#7ddcec", "#8cc4ff", "#a3aefc", "#cdb0ff", "#f5a8de"])
        #expect(ColorPalette.defaultSwatch.hex == "#84e3c8")
    }

    @Test func namesComeFromTheCases() {
        #expect(ColorPalette.mint.name == "Mint")
        #expect(ColorPalette.periwinkle.name == "Periwinkle")
    }

    @Test func looksUpStoredHexCaseInsensitively() {
        #expect(ColorPalette(hex: "#FF7480") == .coral)
        #expect(ColorPalette(hex: "#123456") == nil)
    }
}
