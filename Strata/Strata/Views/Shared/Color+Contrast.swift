//
//  Color+Contrast.swift
//  Strata
//

import SwiftUI

extension Color {
    /// The colour to draw text in on top of this one: near-black on a light
    /// fill, white on a dark one. The project swatches are all pastels, so
    /// white on them is hard to read.
    var onFill: Color {
        guard let rgb = NSColor(self).usingColorSpace(.sRGB) else { return .white }
        // WCAG relative luminance.
        func linear(_ channel: CGFloat) -> CGFloat {
            channel <= 0.03928 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        let luminance = 0.2126 * linear(rgb.redComponent)
            + 0.7152 * linear(rgb.greenComponent)
            + 0.0722 * linear(rgb.blueComponent)
        return luminance > 0.4 ? Color.black.opacity(0.8) : .white
    }
}
