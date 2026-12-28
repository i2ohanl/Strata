//
//  PopUpMenu.swift
//  Strata
//

import SwiftUI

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
