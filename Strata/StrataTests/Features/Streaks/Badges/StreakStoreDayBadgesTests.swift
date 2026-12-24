//
//  StreakStoreDayBadgesTests.swift
//  StrataTests
//

import Foundation
import Testing
@testable import Strata

@MainActor
struct StreakStoreDayBadgesTests {
    private let store: StreakStore
    private let today = CalendarDate("2027-01-10")!

    init() throws {
        store = try StreakStore(database: try AppDatabase.inMemory())
    }

    private func create(_ name: String) throws -> Streak {
        try store.create(name: name, icon: .named("gym"), color: .named("red"), daysPerWeek: 3, today: today)
    }

    @Test func onlyTheDaysMarksInTheCardsOrder() throws {
        let gym = try create("Gym")
        let read = try create("Read")
        let place = StreakBadgePlace(x: 0.2, y: 0.8)
        try store.mark(read.id, on: today, at: place, today: today)
        try store.mark(gym.id, on: today, at: place, today: today)
        try store.mark(gym.id, on: today.adding(days: -1), at: place, today: today)

        #expect(store.badges(on: today).map(\.streak.name) == ["Gym", "Read"])
        #expect(store.badges(on: today.adding(days: -1)).map(\.streak.name) == ["Gym"])
        #expect(store.badges(on: today.adding(days: -2)).isEmpty)
    }

    @Test func aBadgeKeepsItsPlace() throws {
        let gym = try create("Gym")
        let place = StreakBadgePlace(x: 0.3, y: 0.6)
        try store.mark(gym.id, on: today, at: place, today: today)

        #expect(store.badges(on: today).first?.place == place)
    }
}
