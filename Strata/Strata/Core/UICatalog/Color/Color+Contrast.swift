//
//  Color+Contrast.swift
//  Strata
//

import SwiftUI

extension Color {
    /// The project swatches are pastels, so white on them is hard to read.
    var onFill: Color {
        isLight ? .onLightFill : .onDarkFill
    }

    var isLight: Bool {
        guard let rgb = NSColor(self).usingColorSpace(.sRGB) else { return false }
        // WCAG relative luminance.
        func linear(_ channel: CGFloat) -> CGFloat {
            channel <= 0.03928 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        let luminance = 0.2126 * linear(rgb.redComponent)
            + 0.7152 * linear(rgb.greenComponent)
            + 0.0722 * linear(rgb.blueComponent)
        return luminance > 0.4
    }
}
