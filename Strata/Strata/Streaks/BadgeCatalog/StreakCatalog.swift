//
//  StreakCatalog.swift
//  Strata
//

import Foundation

// Icon and color options for streak badges
nonisolated enum StreakCatalog {
    static let icons = [
        StreakIcon(name: "gym", symbolName: "dumbbell.fill"),
        StreakIcon(name: "run", symbolName: "figure.run"),
        StreakIcon(name: "meditate", symbolName: "figure.mind.and.body"),
        StreakIcon(name: "read", symbolName: "book.fill"),
        StreakIcon(name: "study", symbolName: "graduationcap.fill"),
        StreakIcon(name: "code", symbolName: "chevron.left.forwardslash.chevron.right"),
        StreakIcon(name: "focus", symbolName: "brain.head.profile"),
        StreakIcon(name: "flame", symbolName: "flame.fill"),
    ]

    /// `badge` sits behind a white icon; `count` is its pale match, read against the dark interface.
    static let colors = [
        StreakColor(name: "red", badge: "#e5354b", count: "#ff7480"),
        StreakColor(name: "orange", badge: "#e0620d", count: "#ffb26b"),
        StreakColor(name: "gold", badge: "#b27c00", count: "#ffe48a"),
        StreakColor(name: "green", badge: "#45992b", count: "#dcedc1"),
        StreakColor(name: "teal", badge: "#0c9282", count: "#84e3c8"),
        StreakColor(name: "blue", badge: "#2272e8", count: "#8cc4ff"),
        StreakColor(name: "purple", badge: "#8a4be8", count: "#cdb0ff"),
        StreakColor(name: "pink", badge: "#d83aa6", count: "#f5a8de"),
    ]
}
