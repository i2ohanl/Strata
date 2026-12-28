//
//  DialogBandTitle.swift
//  Strata
//

import SwiftUI

/// The title typed straight onto the band; one too long for a line gets smaller and takes two.
struct DialogBandTitle: View {
    let placeholder: String
    @Binding var text: String

    @State private var width: CGFloat = 0

    private static let largeSize: CGFloat = 23
    private static let smallSize: CGFloat = 18

    var body: some View {
        TextField(placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(.secondary), axis: .vertical)
            .textFieldStyle(.plain)
            .font(.system(size: fitsOnOneLine ? Self.largeSize : Self.smallSize, weight: .semibold))
            .lineLimit(1...2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }

    private var fitsOnOneLine: Bool {
        let font = NSFont.systemFont(ofSize: Self.largeSize, weight: .semibold)
        // Leaves room for the caret at the end of the line.
        return width == 0 || (text as NSString).size(withAttributes: [.font: font]).width + 8 <= width
    }
}
