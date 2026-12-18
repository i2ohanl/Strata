//
//  BlockTypeTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

struct BlockTypeTests {
    @Test func coversAllNineTypes() {
        #expect(BlockType.allCases.count == 9)
        #expect(Set(BlockType.allCases.map(\.rawValue)) ==
                ["event", "task", "cloud", "note", "todo", "text", "header_2", "project", "area"])
    }

    @Test func rejectsAnUnknownTypeString() {
        #expect(BlockType(rawValue: "sketch") == nil)
        #expect(BlockType(rawValue: "") == nil)
    }

    @Test func onlyCalendarTypesHaveTime() {
        #expect(BlockType.allCases.filter(\.isCalendarBlock) == [.event, .task, .cloud])
    }

    @Test func onlyContentBlocksMayLiveInsideANote() {
        #expect(BlockType.allCases.filter(\.isContentBlock) == [.note, .todo, .text, .header2])
    }
}
