//
//  CaretRequest.swift
//  Strata
//

import SwiftUI

struct CaretRequest: Equatable {
    enum Place: Equatable {
        case offset(Int)
        case end
        /// Nearest screen x on the first or last line, where an arrow key from the block below or above lands.
        case firstLine(x: CGFloat)
        case lastLine(x: CGFloat)
    }

    let id: UUID
    var place = Place.offset(0)
}
