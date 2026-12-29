//
//  DialogBandTitle.swift
//  Strata
//

import SwiftUI

/// The title typed straight onto the band; one too long for a line gets smaller and takes two.
struct DialogBandTitle: View {
    enum Size {
        case dialog, popover

        var oneLine: CGFloat { self == .dialog ? 23 : 19 }
        var twoLines: CGFloat { self == .dialog ? 18 : 15 }
    }

    let placeholder: String
    @Binding var text: String
    var size = Size.dialog

    @State private var width: CGFloat = 0

    var body: some View {
        TextField(placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(.secondary), axis: .vertical)
            .textFieldStyle(.plain)
            .font(.system(size: fitsOnOneLine ? size.oneLine : size.twoLines, weight: .semibold))
            .lineLimit(1...2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }

    private var fitsOnOneLine: Bool {
        let font = NSFont.systemFont(ofSize: size.oneLine, weight: .semibold)
        // Leaves room for the caret at the end of the line.
        return width == 0 || (text as NSString).size(withAttributes: [.font: font]).width + 8 <= width
    }
}
