//
//  SlashMenuPreference.swift
//  Strata
//

import SwiftUI

struct SlashMenuPreference: PreferenceKey {
    static var defaultValue: SlashMenuRequest? { nil }

    /// Only the field with focus asks, so there's at most one.
    static func reduce(value: inout SlashMenuRequest?, nextValue: () -> SlashMenuRequest?) {
        value = value ?? nextValue()
    }
}
