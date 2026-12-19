//
//  AreaMenuEntryTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct AreaMenuEntryTests {
    @Test func subAreasAreIndentedUnderTheirArea() {
        let uni = area("Uni")
        let semester = area("Semester 1", in: uni)
        let math = area("Math", in: semester)
        let health = area("Health")

        let entries = AreaMenuEntry.entries(for: [uni, semester, math, health])

        #expect(entries.map(\.id) == [uni.id, semester.id, math.id, health.id])
        #expect(entries.map(\.title) == ["Uni", "\u{2003}Semester 1", "\u{2003}\u{2003}Math", "Health"])
    }

    private func area(_ title: String, in parent: Block? = nil) -> Block {
        Block(ownerID: UUID(), parentID: parent?.id, payload: .area(AreaContent(title: title)), updatedAt: Date())
    }
}
