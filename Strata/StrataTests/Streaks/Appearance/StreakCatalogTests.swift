//
//  StreakCatalogTests.swift
//  StrataTests
//

import AppKit
import SwiftUI
import Testing
@testable import Strata

@MainActor
struct StreakCatalogTests {
    @Test(arguments: StreakCatalog.icons)
    func everySymbolExists(icon: StreakIcon) {
        #expect(NSImage(systemSymbolName: icon.symbolName, accessibilityDescription: nil) != nil)
    }

    @Test(arguments: StreakCatalog.colors)
    func everyHexCodeIsValid(color: StreakColor) {
        #expect(Color(hex: color.badge) != nil)
        #expect(Color(hex: color.count) != nil)
    }

    @Test func namesAreUnique() {
        #expect(Set(StreakCatalog.icons.map(\.name)).count == StreakCatalog.icons.count)
        #expect(Set(StreakCatalog.colors.map(\.name)).count == StreakCatalog.colors.count)
    }

    @Test func anUnknownNameIsKeptWithAStandIn() {
        #expect(StreakIcon.named("juggle").name == "juggle")
        #expect(StreakColor.named("puce").name == "puce")
    }
}
