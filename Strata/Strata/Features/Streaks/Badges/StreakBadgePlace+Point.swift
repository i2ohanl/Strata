//
//  StreakBadgePlace+Point.swift
//  Strata
//

import CoreGraphics

extension StreakBadgePlace {
    /// The badge's centre in a box of `size`, keeping the whole badge inside it.
    nonisolated func center(in size: CGSize, badgeSize: CGFloat) -> CGPoint {
        CGPoint(
            x: badgeSize / 2 + x * max(size.width - badgeSize, 0),
            y: badgeSize / 2 + y * max(size.height - badgeSize, 0))
    }
}

extension StreakBadgePlace {
    /// The place that puts a badge's centre at `center`, as near as the box allows.
    nonisolated init(center: CGPoint, in size: CGSize, badgeSize: CGFloat) {
        func fraction(_ offset: CGFloat, _ length: CGFloat) -> Double {
            let room = length - badgeSize
            return room > 0 ? Double((offset - badgeSize / 2) / room) : 0
        }
        self.init(x: fraction(center.x, size.width), y: fraction(center.y, size.height))
    }
}
