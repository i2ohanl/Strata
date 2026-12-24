//
//  StreakStoreTests.swift
//  StrataTests
//

import Foundation
import GRDB
import Testing
@testable import Strata

@MainActor
struct StreakStoreTests {
    private let database: AppDatabase
    private let store: StreakStore
    private let today = CalendarDate("2027-01-10")!
    private let place = StreakBadgePlace(x: 0.7, y: 0.4)

    init() throws {
        database = try AppDatabase.inMemory()
        store = try StreakStore(database: database)
    }

    private func createGym() throws -> Streak {
        try store.create(name: "Gym", icon: .named("gym"), color: .named("red"), daysPerWeek: 3, today: today)
    }

    private func reloaded() throws -> StreakStore {
        let store = try StreakStore(database: database)
        try store.load()
        return store
    }

    /// What is on disk matches what the store holds in memory.
    private func expectSaved() throws {
        let reloaded = try reloaded()
        #expect(reloaded.streaks == store.streaks)
        #expect(reloaded.marks == store.marks)
    }

    // MARK: - Streaks

    @Test func startsEmpty() throws {
        try store.load()

        #expect(store.streaks.isEmpty)
        #expect(store.canCreate)
    }

    @Test func createSavesATrimmedStreak() throws {
        let streak = try store.create(name: "  Gym ", icon: .named("gym"), color: .named("red"), daysPerWeek: 3, today: today)

        #expect(streak.name == "Gym")
        #expect(streak.ownerID == (try database.ownerID()))
        #expect(streak.target == StreakTarget(daysPerWeek: 3, from: today))
        #expect(store.streaks == [streak])
        try expectSaved()
    }

    @Test func storesIconColourAndTargetReadably() throws {
        _ = try createGym()

        let row = try #require(try database.dbQueue.read { db in
            try Row.fetchOne(db, sql: "SELECT icon, color, targets FROM streaks")
        })
        #expect(row["icon"] == "gym")
        #expect(row["color"] == "red")
        #expect(row["targets"] == #"[{"days_per_week":3,"start_date":"2027-01-10"}]"#)
    }

    @Test func aBlankNameIsRefused() throws {
        #expect(throws: StreakStoreError.needsName) {
            try store.create(name: "  ", icon: .named("gym"), color: .named("red"), daysPerWeek: 3, today: today)
        }
        #expect(store.streaks.isEmpty)
    }

    @Test func aFifthStreakIsRefused() throws {
        for _ in 0..<4 { _ = try createGym() }

        #expect(!store.canCreate)
        #expect(throws: StreakStoreError.limitReached) { try createGym() }
        #expect(store.streaks.count == 4)
    }

    @Test func aNewStreakGoesLastAfterADeletion() throws {
        let first = try createGym()
        let second = try createGym()
        try store.delete(id: first.id)
        let third = try createGym()

        #expect(store.streaks.map(\.id) == [second.id, third.id])
        try expectSaved()
    }

    @Test func updateChangesEverythingButTheMarks() throws {
        let streak = try createGym()
        try store.mark(streak.id, on: today, at: place, today: today)
        let later = today.adding(days: 30)

        try store.update(id: streak.id, name: "Run", icon: .named("run"), color: .named("blue"), daysPerWeek: 5, today: later)

        let updated = try #require(store.streaks.first)
        #expect(updated.name == "Run")
        #expect(updated.icon == .named("run"))
        #expect(updated.color == .named("blue"))
        #expect(updated.target.value(on: later.adding(days: -1)) == 3)
        #expect(updated.target.value(on: later) == 5)
        #expect(store.marks[streak.id] == [today: place])
        try expectSaved()
    }

    @Test func updateWithTheSameTargetAddsNoChange() throws {
        let streak = try createGym()

        try store.update(id: streak.id, name: "Lift", icon: .named("gym"), color: .named("red"), daysPerWeek: 3,
                         today: today.adding(days: 30))

        #expect(store.streaks.first?.target == streak.target)
    }

    @Test func deleteRemovesItsMarksOnly() throws {
        let gym = try createGym()
        let other = try createGym()
        try store.mark(gym.id, on: today, at: place, today: today)
        try store.mark(other.id, on: today, at: place, today: today)

        try store.delete(id: gym.id)

        let owners = try database.dbQueue.read { db in
            try String.fetchAll(db, sql: "SELECT streak_id FROM streak_marks")
        }
        #expect(owners == [other.id.uuidString])
        try expectSaved()
    }

    // MARK: - Marks

    @Test func markingSavesThePlace() throws {
        let streak = try createGym()

        try store.mark(streak.id, on: today, at: place, today: today)

        #expect(store.marks[streak.id] == [today: place])
        #expect(store.progress(of: streak, today: today).count == 1)
        try expectSaved()
    }

    @Test func markingADayAgainMovesItsBadge() throws {
        let streak = try createGym()
        let corner = StreakBadgePlace(x: 0, y: 1)
        try store.mark(streak.id, on: today, at: place, today: today)

        try store.mark(streak.id, on: today, at: corner, today: today)

        #expect(store.marks[streak.id] == [today: corner])
        try expectSaved()
    }

    @Test func anEarlierDayCanBeMarkedButNotALaterOne() throws {
        let streak = try createGym()
        let earlier = today.adding(days: -40)

        try store.mark(streak.id, on: earlier, at: place, today: today)
        #expect(throws: StreakStoreError.futureDay) {
            try store.mark(streak.id, on: today.adding(days: 1), at: place, today: today)
        }

        #expect(store.marks[streak.id] == [earlier: place])
        try expectSaved()
    }

    @Test func movingToAnotherDayTakesTheMarkThere() throws {
        let streak = try createGym()
        let yesterday = today.adding(days: -1)
        let corner = StreakBadgePlace(x: 1, y: 1)
        try store.mark(streak.id, on: today, at: place, today: today)

        try store.moveMark(streak.id, from: today, to: yesterday, at: corner, today: today)

        #expect(store.marks[streak.id] == [yesterday: corner])
        try expectSaved()
    }

    @Test func movingOntoAMarkedDayLeavesOneMark() throws {
        let streak = try createGym()
        let yesterday = today.adding(days: -1)
        let corner = StreakBadgePlace(x: 1, y: 1)
        try store.mark(streak.id, on: yesterday, at: place, today: today)
        try store.mark(streak.id, on: today, at: place, today: today)

        try store.moveMark(streak.id, from: today, to: yesterday, at: corner, today: today)

        #expect(store.marks[streak.id] == [yesterday: corner])
        try expectSaved()
    }

    @Test func movingWithinADayKeepsTheMark() throws {
        let streak = try createGym()
        let corner = StreakBadgePlace(x: 1, y: 1)
        try store.mark(streak.id, on: today, at: place, today: today)

        try store.moveMark(streak.id, from: today, to: today, at: corner, today: today)

        #expect(store.marks[streak.id] == [today: corner])
        try expectSaved()
    }

    @Test func aRefusedMoveLeavesTheMarkWhereItWas() throws {
        let streak = try createGym()
        try store.mark(streak.id, on: today, at: place, today: today)

        #expect(throws: StreakStoreError.futureDay) {
            try store.moveMark(streak.id, from: today, to: today.adding(days: 1), at: place, today: today)
        }

        #expect(store.marks[streak.id] == [today: place])
        try expectSaved()
    }

    @Test func unmarkingRemovesOnlyThatDay() throws {
        let streak = try createGym()
        let yesterday = today.adding(days: -1)
        try store.mark(streak.id, on: yesterday, at: place, today: today)
        try store.mark(streak.id, on: today, at: place, today: today)

        try store.unmark(streak.id, on: today)

        #expect(store.marks[streak.id] == [yesterday: place])
        try expectSaved()
    }

    @Test func aDeletedStreakCannotBeMarkedOrChanged() throws {
        let streak = try createGym()
        try store.delete(id: streak.id)

        #expect(throws: StreakStoreError.notFound) {
            try store.mark(streak.id, on: today, at: place, today: today)
        }
        #expect(throws: StreakStoreError.notFound) {
            try store.update(id: streak.id, name: "Gym", icon: .named("gym"), color: .named("red"), daysPerWeek: 3, today: today)
        }
        #expect(throws: StreakStoreError.notFound) { try store.delete(id: streak.id) }
    }

    @Test func toggleTodayMarksApartFromOtherBadgesThenTakesItBack() throws {
        let first = try createGym()
        let second = try createGym()

        try store.toggleToday(first.id, today: today)
        try store.toggleToday(second.id, today: today)
        #expect(store.marks[first.id]?[today] != store.marks[second.id]?[today])

        try store.toggleToday(first.id, today: today)
        #expect(store.marks[first.id] == [:])
        #expect(store.marks[second.id]?.count == 1)
        try expectSaved()
    }

    // MARK: - Card

    @Test func theCardStartsAsAGridWithBadgesShown() throws {
        try store.load()

        #expect(store.cardSize == .grid)
        #expect(store.showsBadgesOnCalendar)
    }

    @Test func theCardSizeAndHiddenBadgesAreRemembered() throws {
        try store.setCardSize(.list)
        try store.setShowsBadgesOnCalendar(false)

        let reloaded = try reloaded()
        #expect(reloaded.cardSize == .list)
        #expect(!reloaded.showsBadgesOnCalendar)
    }
}
