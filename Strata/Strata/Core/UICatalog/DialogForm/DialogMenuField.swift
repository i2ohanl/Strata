//
//  DialogMenuField.swift
//  Strata
//

import SwiftUI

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
