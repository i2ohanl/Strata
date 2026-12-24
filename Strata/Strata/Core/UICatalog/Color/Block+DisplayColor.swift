//
//  Block+DisplayColor.swift
//  Strata
//

import SwiftUI

extension Block {
    func displayColor(projectColor: String?) -> Color {
        Color(stored: ownColor ?? projectColor)
    }
}
