//
//  ToastManagerTests.swift
//  FakeShoppeTests
//

import Testing
@testable import FakeShoppe

@MainActor
@Suite("ToastManager")
struct ToastManagerTests {
    @Test("A burst of toasts is queued, not overwritten")
    func queuesToasts() {
        let manager = ToastManager()
        manager.show("One")
        manager.show("Two")
        manager.show("Three")

        #expect(manager.currentToast?.message == "One")
        #expect(manager.queuedCount == 2)
    }

    @Test("An exact repeat of a showing or queued toast is ignored")
    func ignoresRepeats() {
        let manager = ToastManager()
        manager.show("Saved")
        manager.show("Saved")
        manager.show("Other")
        manager.show("Other")

        #expect(manager.queuedCount == 1)
    }

    @Test("Dismissing shows the next queued toast")
    func dismissAdvances() async throws {
        let manager = ToastManager()
        manager.show("One")
        manager.show("Two")

        manager.dismissCurrent()
        #expect(manager.currentToast == nil)

        try await Task.sleep(for: .milliseconds(400))
        #expect(manager.currentToast?.message == "Two")
        #expect(manager.queuedCount == 0)
    }

    @Test("A toast action runs and dismisses the toast")
    func actionRuns() {
        let manager = ToastManager()
        var tapped = false
        manager.show("Removed", action: ToastAction(title: "Undo") { tapped = true })

        manager.performAction()

        #expect(tapped)
        #expect(manager.currentToast == nil)
    }
}
