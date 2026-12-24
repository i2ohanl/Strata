//
//  StreakBadgeDraggingTests.swift
//  StrataTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Strata

@MainActor
struct StreakBadgeDraggingTests {
    private let dragging = StreakBadgeDragging(badgeSize: 20)
    private let monday = CalendarDate("2026-12-14")!
    private let tuesday = CalendarDate("2026-12-15")!
    private let streak = Streak(
        id: UUID(), ownerID: UUID(), name: "Gym", icon: .named("gym"), color: .named("red"),
        target: StreakTarget(daysPerWeek: 3, from: CalendarDate("2026-12-01")!), position: 0, updatedAt: .now)

    private let mondayBox = UUID()
    private let tuesdayBox = UUID()

    init() {
        dragging.setFrame(CGRect(x: 100, y: 0, width: 120, height: 100), of: monday, by: mondayBox)
        dragging.setFrame(CGRect(x: 220, y: 0, width: 120, height: 100), of: tuesday, by: tuesdayBox)
    }

    @Test func aBadgeLandsWhereItIsLetGoNotUnderThePointer() {
        let place = StreakBadgePlace(x: 0.5, y: 0.5)
        // Its centre is at (160, 50); grabbed 5 pt right of it.
        dragging.begin(streak, from: monday, place: place, at: CGPoint(x: 165, y: 50))

        let drop = dragging.finish(at: CGPoint(x: 165 + 120, y: 50))

        #expect(drop == .init(streakID: streak.id, fromDay: monday, day: tuesday, place: place))
        #expect(dragging.drag == nil)
    }

    @Test func fromTheCardTheBadgeIsCarriedByItsCentre() {
        dragging.begin(streak, from: nil, place: nil, at: CGPoint(x: 10, y: 400))

        let drop = dragging.finish(at: CGPoint(x: 230, y: 10))

        #expect(drop == .init(streakID: streak.id, fromDay: nil, day: tuesday, place: StreakBadgePlace(x: 0, y: 0)))
    }

    @Test func letGoOffTheDaysDropsNothing() {
        dragging.begin(streak, from: monday, place: StreakBadgePlace(x: 0, y: 0), at: CGPoint(x: 110, y: 10))

        #expect(dragging.finish(at: CGPoint(x: 10, y: 500)) == nil)
        #expect(dragging.drag == nil)
    }

    @Test func nothingIsPickedUpWithNoDaysOnScreen() {
        dragging.forgetFrame(of: monday, by: mondayBox)
        dragging.forgetFrame(of: tuesday, by: tuesdayBox)

        dragging.begin(streak, from: nil, place: nil, at: .zero)

        #expect(dragging.drag == nil)
    }

    @Test func aBoxGoingAwayDoesNotForgetItsReplacement() {
        let newMondayBox = UUID()
        dragging.setFrame(CGRect(x: 100, y: 0, width: 120, height: 100), of: monday, by: newMondayBox)

        dragging.forgetFrame(of: monday, by: mondayBox)
        dragging.begin(streak, from: nil, place: nil, at: .zero)

        #expect(dragging.finish(at: CGPoint(x: 160, y: 50))?.day == monday)
    }

    @Test func onlyTheCarriedBadgeIsHidden() {
        dragging.begin(streak, from: monday, place: StreakBadgePlace(x: 0, y: 0), at: CGPoint(x: 110, y: 10))

        #expect(dragging.isCarrying(streak.id, from: monday))
        #expect(!dragging.isCarrying(streak.id, from: tuesday))
        #expect(!dragging.isCarrying(streak.id, from: nil))
    }
}
