//
//  AnchoredPopover.swift
//  Strata
//

import SwiftUI

/// Animates opening and closing only. SwiftUI's `popover` also animates out and in to move; this one jumps to a new anchor.
struct AnchoredPopover<Content: View>: NSViewRepresentable {
    struct Anchor: Equatable {
        let rect: CGRect
        let edge: NSRectEdge
    }

    /// `nil` closes it.
    let anchor: Anchor?
    @ViewBuilder let content: Content

    func makeNSView(context: Context) -> NSView { FlippedView() }

    func updateNSView(_ view: NSView, context: Context) {
        context.coordinator.update(anchor: anchor, content: content, in: view)
    }

    static func dismantleNSView(_ view: NSView, coordinator: Coordinator) {
        coordinator.popover.close()
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    @MainActor
    final class Coordinator {
        let popover = NSPopover()
        private var host: NSHostingController<Content>?
        private var shownAnchor: Anchor?

        init() {
            popover.behavior = .applicationDefined
        }

        func update(anchor: Anchor?, content: Content, in view: NSView) {
            guard let anchor, view.window != nil else {
                popover.animates = true
                popover.close()
                shownAnchor = nil
                return
            }
            popover.animates = shownAnchor == nil
            if let host {
                host.rootView = content
            } else {
                let host = NSHostingController(rootView: content)
                host.sizingOptions = .preferredContentSize
                popover.contentViewController = host
                self.host = host
            }
            guard anchor != shownAnchor || !popover.isShown else { return }
            shownAnchor = anchor
            popover.show(relativeTo: anchor.rect, of: view, preferredEdge: anchor.edge)
        }
    }

    /// Matches SwiftUI's top-left origin.
    private final class FlippedView: NSView {
        override var isFlipped: Bool { true }
    }
}
