//
//  View+OptionHold.swift
//  Strata
//

import SwiftUI

extension View {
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
