//
//  DialogFields.swift
//  Strata
//

import SwiftUI

/// A form field under its small label. `note` sits at the label's right, such as a character count.
struct DialogFormField<Content: View>: View {
    let label: String
    var note: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label)
                Spacer(minLength: 8)
                if let note { Text(note).monospacedDigit() }
            }
            .font(.system(size: 12))
            .foregroundStyle(.secondary)

            content
                .font(.system(size: 15))
                .frame(minHeight: 24, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension View {
    /// A form field is plain text until it has focus. The box is drawn around it, so nothing moves.
    func dialogFieldFocus(_ isFocused: Bool) -> some View {
        background {
            if isFocused {
                RoundedRectangle(cornerRadius: 7)
                    .fill(.focusedFieldFill)
                    .strokeBorder(.tint, lineWidth: 1.5)
                    .padding(.horizontal, -5.5)
                    .padding(.vertical, -4)
            }
        }
    }
}

/// What is wrong with a field, or with saving. Nothing while there is no message.
struct DialogProblem: View {
    let message: String?

    init(_ message: String?) { self.message = message }

    var body: some View {
        if let message {
            Label(message, systemImage: "exclamationmark.circle")
                .labelIconToTitleSpacing(6)
                .font(.system(size: 13))
                .foregroundStyle(.danger)
                .lineLimit(2)
        }
    }
}

/// The chosen value of a field that opens a menu or a pop-out.
struct DialogMenuValue: View {
    let text: String
    var dotColor: Color?
    /// For a value that is inherited, not chosen.
    var isQuiet = false
    /// For a value that can't be changed.
    var isFixed = false

    var body: some View {
        HStack(spacing: 8) {
            if let dotColor {
                Circle()
                    .fill(dotColor)
                    .frame(width: 10, height: 10)
            }
            HStack(spacing: 6) {
                Text(text)
                    .foregroundStyle(isQuiet || isFixed ? .secondary : .primary)
                    .lineLimit(1)
                if !isFixed {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
        }
        .contentShape(Rectangle())
    }
}

/// A field that opens a menu of choices. SwiftUI's own `Menu` can't be opened by a key press.
struct DialogMenuField<Stop: Hashable>: View {
    let label: String
    let value: String
    var dotColor: Color?
    let items: [PopUpMenu.Item]
    let stop: Stop
    let focus: FocusState<Stop?>.Binding
    @Binding var isOpen: Bool

    var body: some View {
        DialogFormField(label: label) {
            Button { isOpen = true } label: {
                DialogMenuValue(text: value, dotColor: dotColor)
            }
            .buttonStyle(.plain)
            .focusable(false)
            .accessibilityLabel(label)
            .accessibilityValue(value)
            .background(PopUpMenu(items: items, isOpen: $isOpen))
            .dialogFieldFocus(focus.wrappedValue == stop || isOpen)
            .dialogKeyStop(stop, focus: focus, keys: [.space, .downArrow, .upArrow]) { _ in isOpen = true }
        }
    }
}

/// Opens a native menu under the view it's the background of, while `isOpen` is on.
struct PopUpMenu: NSViewRepresentable {
    struct Item {
        let title: String
        var isSelected = false
        var startsSection = false
        let action: () -> Void
    }

    let items: [Item]
    @Binding var isOpen: Bool

    private static let gap: CGFloat = 8

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ view: NSView, context: Context) {
        let coordinator = context.coordinator
        guard isOpen, !coordinator.isShowing else { return }
        coordinator.isShowing = true
        // On the run loop, not the main queue, which would stand still until the menu closes.
        RunLoop.main.perform {
            MainActor.assumeIsolated {
                show(under: view, target: coordinator)
                coordinator.isShowing = false
                isOpen = false
            }
        }
    }

    private func show(under view: NSView, target: Coordinator) {
        guard view.window != nil else { return }
        let menu = NSMenu()
        for item in items {
            if item.startsSection { menu.addItem(.separator()) }
            menu.addItem(menuItem(for: item, target: target))
        }
        let bottom = view.isFlipped ? view.bounds.maxY + Self.gap : -Self.gap
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: bottom), in: view)
    }

    private func menuItem(for item: Item, target: Coordinator) -> NSMenuItem {
        let menuItem = NSMenuItem(title: item.title, action: #selector(Coordinator.pick), keyEquivalent: "")
        menuItem.target = target
        menuItem.representedObject = item.action
        menuItem.state = item.isSelected ? .on : .off
        return menuItem
    }

    final class Coordinator: NSObject {
        var isShowing = false

        @objc func pick(_ sender: NSMenuItem) {
            (sender.representedObject as? () -> Void)?()
        }
    }
}

/// `name` and `shown` can differ from `selection` where the colour is inherited, not chosen.
struct DialogColorField<Stop: Hashable>: View {
    let name: String
    let shown: Color
    var isInherited = false
    /// Off while `shown` isn't in the palette.
    var marksSelection = true
    @Binding var selection: ColorPalette
    let stop: Stop
    let focus: FocusState<Stop?>.Binding
    @Binding var isOpen: Bool

    var body: some View {
        DialogFormField(label: "Colour") {
            Button { isOpen = true } label: {
                DialogMenuValue(text: name, dotColor: shown, isQuiet: isInherited)
            }
            .buttonStyle(.plain)
            .focusable(false)
            .accessibilityLabel("Colour")
            .accessibilityValue(name)
            .dialogFieldFocus(focus.wrappedValue == stop || isOpen)
            .dialogKeyStop(stop, focus: focus, keys: [.space, .downArrow, .upArrow]) { _ in isOpen = true }
            // Outside the key stop, which would otherwise take the pop-out's arrows and Space.
            .popover(isPresented: $isOpen, arrowEdge: .bottom) {
                PalettePicker(selection: $selection, takesKeyboard: true,
                              marksSelection: marksSelection) { isOpen = false }
            }
        }
    }
}
