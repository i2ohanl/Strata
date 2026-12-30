//
//  DayOverviewPeek.swift
//  Strata
//

import SwiftUI

/// Shows a day's overview over the month's weeks while Option is held and the pointer rests on the day.
struct DayOverviewPeek: ViewModifier {
    let isEnabled: Bool
    let weeks: [[CalendarDate]]
    let overview: (CalendarDate) -> DayOverview

    @State private var peek = DayPeek()
    @State private var size = CGSize.zero

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
            .onContinuousHover { phase in
                let hovered: CalendarDate? = if case let .active(point) = phase { geometry.day(at: point) } else { nil }
                var next = peek
                next.hover(hovered)
                if next != peek { peek = next }
            }
            .onOptionHold { isHeld in
                peek.setOptionHeld(isHeld && isEnabled)
            }
            .onChange(of: isEnabled) { _, isEnabled in
                if !isEnabled { peek.setOptionHeld(false) }
            }
            .task(id: peek.pendingDay) {
                guard peek.pendingDay != nil, (try? await Task.sleep(for: DayPeek.delay)) != nil else { return }
                peek.openPendingDay()
            }
            .background {
                AnchoredPopover(anchor: peek.shownDay.flatMap(anchor(for:))) {
                    peek.shownDay.map(overview)
                }
            }
    }

    private var geometry: MonthWeeksGeometry { MonthWeeksGeometry(weeks: weeks, size: size) }

    /// Opens towards the middle of the month, as the new-item popover does.
    private func anchor(for day: CalendarDate) -> AnchoredPopover<DayOverview?>.Anchor? {
        geometry.frame(of: day).map { frame in
            .init(rect: frame, edge: frame.midX < size.width * 4 / 7 ? .maxX : .minX)
        }
    }
}

/// Animates opening and closing only. SwiftUI's `popover` also animates out and in to move; this one jumps to a new anchor.
private struct AnchoredPopover<Content: View>: NSViewRepresentable {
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

private extension View {
    /// Reports Option held on its own. Another key ends the hold, so typing a character such as Option-E's accent doesn't count as one.
    func onOptionHold(_ action: @escaping (Bool) -> Void) -> some View {
        modifier(OptionHold(action: action))
    }
}

private struct OptionHold: ViewModifier {
    let action: (Bool) -> Void

    @State private var monitor: Any?

    func body(content: Content) -> some View {
        content
            .onAppear {
                guard monitor == nil else { return }
                // Watches the whole app, because the popover's own window can be the one receiving keys.
                monitor = NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged, .keyDown]) { event in
                    let modifiers = event.modifierFlags.intersection([.command, .shift, .option, .control])
                    action(event.type == .flagsChanged && modifiers == .option)
                    return event
                }
            }
            .onDisappear {
                monitor.map(NSEvent.removeMonitor)
                monitor = nil
                action(false)
            }
            // The app can be left before Option is let go, and then the release is never seen here.
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
                action(false)
            }
    }
}
