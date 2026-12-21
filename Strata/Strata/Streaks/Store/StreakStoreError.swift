//
//  StreakStoreError.swift
//  Strata
//

import Foundation

nonisolated enum StreakStoreError: LocalizedError, Equatable {
    case notFound
    case needsName
    case limitReached
    case futureDay

    var errorDescription: String? {
        switch self {
        case .notFound: "This streak no longer exists."
        case .needsName: "Give the streak a name."
        case .limitReached: "Delete a streak before adding another."
        case .futureDay: "A day can't be marked before it comes."
        }
    }
}
