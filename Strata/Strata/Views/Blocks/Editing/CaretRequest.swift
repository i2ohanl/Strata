//
//  CaretRequest.swift
//  Strata
//

import SwiftUI

/// "Block `id`: take focus, with the caret at `place`."
struct CaretRequest: Equatable {
    enum Place: Equatable {
        /// This many characters in.
        case offset(Int)
        case end
        /// On the first or last line, nearest screen x `x` — where an arrow
        /// key from the block below or above lands.
        case firstLine(x: CGFloat)
        case lastLine(x: CGFloat)
    }

    let id: UUID
    var place = Place.offset(0)
}
