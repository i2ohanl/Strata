//
//  EnvironmentValues+TextSaveFlusher.swift
//  Strata
//

import SwiftUI

extension EnvironmentValues {
    /// The page's `TextSaveFlusher`, for fields to register with. `nil` where
    /// nothing will flush them, such as a preview.
    @Entry var textSaveFlusher: TextSaveFlusher? = nil
}
