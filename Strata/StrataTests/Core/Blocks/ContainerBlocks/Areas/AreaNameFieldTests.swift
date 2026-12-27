//
//  AreaNameFieldTests.swift
//  StrataTests
//

import AppKit
import Observation
import SwiftUI
import Testing
@testable import Strata

@MainActor
struct AreaNameFieldTests {
    @Observable
    final class Page {
        var isOpen = true
        var hasAppeared = false
        var savedNames: [String] = []
    }

    private struct PageView: View {
        let page: Page

        var body: some View {
            if page.isOpen {
                AreaNameField(initialName: "Health", onSave: { page.savedNames.append($0) }, onCancel: {})
                    .onAppear { page.hasAppeared = true }
            }
        }
    }

    @Test func leavingThePageSavesTheNameOnce() async throws {
        let page = Page()
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100), styleMask: [], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: PageView(page: page))
        window.layoutIfNeeded()
        try await wait { page.hasAppeared }
        #expect(page.savedNames.isEmpty)

        page.isOpen = false
        try await wait { !page.savedNames.isEmpty }

        #expect(page.savedNames == ["Health"])
    }

    private func wait(until isDone: () -> Bool) async throws {
        for _ in 0..<100 where !isDone() { try await Task.sleep(for: .milliseconds(20)) }
    }
}
