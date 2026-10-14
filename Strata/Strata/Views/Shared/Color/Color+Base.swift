//
//  Color+Base.swift
//  Strata
//

import SwiftUI

// Tier one of the interface colour system: the colours themselves, opaque,
// named by what they REPRESENT and not by what they look like. Views ask for
// a role (`.danger`), never for a literal (`.red`), so restyling the app means
// editing the tiers and nothing else.
//
// The three tiers:
//   1. Colours           — this file. No opacity here, ever.
//   2. Strengths         — `Strength.swift`. Named opacity levels, no colour.
//   3. Combinations      — `Color+Pairings.swift`. A colour from tier one with a
//                          strength from tier two, named for the job it does
//                          (`.scrim`, `.dropShadow`).
//
// How to use it:
// - Reach for a tier-three combination first when you are drawing the
//   interface around the content (dialogs, fields, buttons, borders, shadows).
//   If none fits, add one there, built from a colour here and a
//   strength. Don't paste a literal into a view.
// - If the colour is needed bare, or no existing role says what it is, add a
//   role here, named for its meaning, with a comment saying what it
//   represents and where it is used.
// - The shade colours are bases for tier three. A view shouldn't use one bare.
// - What stays out of here: the project palette and anything derived from a
//   block's own colour (`Color.project(stored:)`, `Block.ownColor`) — that is
//   the user's data, not interface colour — and system styles that already
//   adapt (`.primary`, `.secondary`, `.tint`, `.quaternary`, materials).
// - The app is dark-mode only for now, so these are tuned for a dark
//   background (a light shade lifts, a dark shade sinks).
//
// Declared on `ShapeStyle` so they read the same in `.foregroundStyle(.danger)`
// and `.fill(.draftBorder)` as in `Color.draftBorder` used as a view.
extension ShapeStyle where Self == Color {

    // MARK: Status

    /// Something that went wrong or can't be undone: error messages and
    /// delete actions.
    static var danger: Color { .red }

    // MARK: Marks

    /// The border drawn around the item being created, in the calendar
    /// preview, so it stands out among the blocks that already exist.
    static var draftBorder: Color { .white }

    // MARK: Text on a fill

    /// Text on a dark fill. Pair with `onLightFill` (tier three);
    /// `Color.onFill` picks between them for a given background.
    static var onDarkFill: Color { .white }

    // MARK: Shades — bases for tier three, not for use bare

    /// The darkening base: shadows, dimming layers, borders and shades that
    /// sink what is beneath them.
    static var shadeDark: Color { .black }

    /// The lightening base: highlights that lift what is beneath them.
    static var shadeLight: Color { .white }

    /// The mid-grey base: borders that should read on any background.
    static var shadeNeutral: Color { .gray }
}
