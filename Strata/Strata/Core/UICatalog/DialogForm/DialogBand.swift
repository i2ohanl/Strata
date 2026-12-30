//
//  DialogBand.swift
//  Strata
//

import SwiftUI

/// The new item as a band of its colour: `placement` sits in the side column, `title` over the form.
struct DialogBand<Placement: View, Title: View>: View {
    let fill: Color
    /// An untitled item is only an outline.
    let isOutlined: Bool
    /// From the dialog's left edge to the band's.
    let leadingInset: CGFloat
    @ViewBuilder let placement: Placement
    @ViewBuilder let title: Title

    private let shape = UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 10)
    private static var outlineWidth: CGFloat { 1.5 }

    var body: some View {
        HStack(spacing: 0) {
            placement
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(1)
                .foregroundStyle(placementInk)
                .padding(.leading, 12)
                .padding(.trailing, 10)
                .frame(width: DialogMetrics.sideColumnWidth - leadingInset, alignment: .leading)

            title
                .foregroundStyle(isOutlined ? AnyShapeStyle(.primary) : AnyShapeStyle(fill.onFill))
                .padding(.leading, DialogMetrics.formInset)
                .padding(.trailing, DialogMetrics.trailingInset)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: DialogMetrics.bandHeight)
        .background(fill.opacity(isOutlined ? .faint : nil), in: shape)
        .overlay {
            if isOutlined {
                shape
                    .strokeBorder(fill.opacity(.strong),
                                  style: StrokeStyle(lineWidth: Self.outlineWidth, dash: [5, 4]))
                    // The band runs off the dialog's right edge, so it has no outline there.
                    .padding(.trailing, -Self.outlineWidth)
            }
        }
        .clipped()
        .padding(.leading, leadingInset)
    }

    /// Dark fills, such as an area's grey, can't be read as text on the dialog.
    private var placementInk: AnyShapeStyle {
        guard isOutlined else { return AnyShapeStyle(fill.onFill) }
        return fill.isLight ? AnyShapeStyle(fill) : AnyShapeStyle(.secondary)
    }
}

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

#Preview("Dialog pieces") {
    @Previewable @State var title = "Conference talk"
    @Previewable @State var tab = "Project"
    @Previewable @State var color = ColorPalette.mint
    @Previewable @State var isPickingColor = false
    @Previewable @FocusState var focus: String?

    VStack(alignment: .leading, spacing: 24) {
        DialogTypeTabs(tabs: ["Project", "Area"], selection: $tab, label: { $0 }, stop: "tabs", focus: $focus)
            .padding(.leading, DialogMetrics.sideColumnWidth + DialogMetrics.formInset - 3)
        DialogBand(fill: tab == "Area" ? .areaBand : Color(color.assetName), isOutlined: title.isEmpty,
                   leadingInset: 28) {
            Text("In University")
        } title: {
            DialogBandTitle(placeholder: "New \(tab.lowercased())", text: $title)
        }
        HStack(alignment: .top, spacing: 20) {
            DialogFormField(label: "Area") { DialogMenuValue(text: "University") }
            DialogColorField(name: color.name, shown: Color(color.assetName), selection: $color,
                             stop: "colour", focus: $focus, isOpen: $isPickingColor)
        }
        .padding(.leading, DialogMetrics.sideColumnWidth + DialogMetrics.formInset)
        DialogFooter(confirmTitle: "Create \(tab.lowercased())", canConfirm: !title.isEmpty,
                     cancelStop: "cancel", confirmStop: "create", focus: $focus,
                     onCancel: {}, onConfirm: {})
            .padding(.trailing, 20)
    }
    .padding(.vertical, 28)
    .frame(width: 800)
    .preferredColorScheme(.dark)
}
