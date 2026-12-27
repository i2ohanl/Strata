//
//  View+CommandHold.swift
//  Strata
//

import SwiftUI

extension View {
    /// Reports Cmd held on its own. Another key ends the hold, so a shortcut such as Cmd-T doesn't count as one.
    func onCommandHold(_ action: @escaping (Bool) -> Void) -> some View {
        modifier(CommandHold(action: action))
    }
}

private struct CommandHold: ViewModifier {
    let action: (Bool) -> Void

    @State private var monitor: Any?

    func body(content: Content) -> some View {
        content
            .onAppear {
                guard monitor == nil else { return }
                // Watches the whole app, because the popover's own window can be the one receiving keys.
                monitor = NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged, .keyDown]) { event in
                    let modifiers = event.modifierFlags.intersection([.command, .shift, .option, .control])
                    action(event.type == .flagsChanged && modifiers == .command)
                    return event
                }
            }
            .onDisappear {
                monitor.map(NSEvent.removeMonitor)
                monitor = nil
                action(false)
            }
            // Cmd-Tab leaves the app before Cmd is let go, so the release is never seen here.
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
                action(false)
            }
    }
}
