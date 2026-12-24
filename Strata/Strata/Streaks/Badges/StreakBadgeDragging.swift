//
//  StreakBadgeDragging.swift
//  Strata
//

import CoreGraphics
import Foundation
import Observation

/// A badge being carried from the card or a day to another day, and where the days are on screen.
/// Positions are in the window's coordinates.
@Observable
final class StreakBadgeDragging {
    struct Drag: Equatable {
        let streak: Streak
        /// `nil` when it came from the card.
        let fromDay: CalendarDate?
        var location: CGPoint
        /// From the badge's centre to the pointer, so the badge doesn't jump to centre itself under it.
        let grabOffset: CGVector

        var badgeCenter: CGPoint { CGPoint(x: location.x - grabOffset.dx, y: location.y - grabOffset.dy) }
    }

    struct Drop: Equatable {
        let streakID: Streak.ID
        let fromDay: CalendarDate?
        let day: CalendarDate
        let place: StreakBadgePlace
    }

    let badgeSize: CGFloat

    private(set) var drag: Drag?
    @ObservationIgnored private var dayFrames: [CalendarDate: CGRect] = [:]
    @ObservationIgnored private var frameOwners: [CalendarDate: UUID] = [:]

    init(badgeSize: CGFloat) {
        self.badgeSize = badgeSize
    }

    // MARK: - Days

    func setFrame(_ frame: CGRect, of day: CalendarDate, by owner: UUID) {
        dayFrames[day] = frame
        frameOwners[day] = owner
    }

    /// Only the box that set a day's frame can forget it: a box on its way out can disappear after its replacement appeared.
    func forgetFrame(of day: CalendarDate, by owner: UUID) {
        guard frameOwners[day] == owner else { return }
        dayFrames[day] = nil
        frameOwners[day] = nil
    }

    func day(at point: CGPoint) -> CalendarDate? {
        dayFrames.first { $0.value.contains(point) }?.key
    }

    // MARK: - Carrying

    /// From a day, the badge is picked up where it was grabbed; from the card, by its centre.
    /// Nothing starts while no day is on screen.
    func begin(_ streak: Streak, from day: CalendarDate?, place: StreakBadgePlace?, at location: CGPoint) {
        guard !dayFrames.isEmpty else { return }
        var offset = CGVector.zero
        if let day, let place, let frame = dayFrames[day] {
            let center = place.center(in: frame.size, badgeSize: badgeSize)
            offset = CGVector(dx: location.x - frame.minX - center.x, dy: location.y - frame.minY - center.y)
        }
        drag = Drag(streak: streak, fromDay: day, location: location, grabOffset: offset)
    }

    func move(to location: CGPoint) {
        drag?.location = location
    }

    /// Ends the drag: a drop on a day, or `nil` when let go anywhere else.
    func finish(at location: CGPoint) -> Drop? {
        guard var drag else { return nil }
        self.drag = nil
        drag.location = location
        guard let day = day(at: drag.badgeCenter), let frame = dayFrames[day] else { return nil }
        let center = CGPoint(x: drag.badgeCenter.x - frame.minX, y: drag.badgeCenter.y - frame.minY)
        return Drop(
            streakID: drag.streak.id, fromDay: drag.fromDay, day: day,
            place: StreakBadgePlace(center: center, in: frame.size, badgeSize: badgeSize))
    }

    func cancel() {
        drag = nil
    }

    func isCarrying(_ streakID: Streak.ID, from day: CalendarDate?) -> Bool {
        drag?.streak.id == streakID && drag?.fromDay == day
    }
}
