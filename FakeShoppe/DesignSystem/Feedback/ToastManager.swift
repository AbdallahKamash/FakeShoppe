//
//  ToastManager.swift
//  FakeShoppe
//

import SwiftUI

/// Shows one toast at a time and queues the rest, so a burst of messages
/// isn't lost. Every toast is announced to VoiceOver.
@MainActor
@Observable
final class ToastManager {

    private(set) var currentToast: ToastData?
    private var queue: [ToastData] = []
    private var dismissTask: Task<Void, Never>?

    init() {}

    func show(_ message: String, type: ToastType = .info, action: ToastAction? = nil) {
        let toast = ToastData(message: message, type: type, action: action)
        // Ignore an exact repeat of what's already showing or waiting.
        if currentToast?.message == message || queue.contains(where: { $0.message == message }) { return }
        if currentToast == nil {
            present(toast)
        } else {
            queue.append(toast)
        }
    }

    /// Hides the current toast and shows the next queued one, if any.
    func dismissCurrent() {
        dismissTask?.cancel()
        withMotion(.standard) { currentToast = nil }
        guard !queue.isEmpty else { return }
        let next = queue.removeFirst()
        dismissTask = Task { [weak self] in
            // A short gap so consecutive toasts read as separate messages.
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            self?.present(next)
        }
    }

    func performAction() {
        currentToast?.action?.handler()
        dismissCurrent()
    }

    /// Number of toasts waiting behind the current one (for tests).
    var queuedCount: Int { queue.count }

    private func present(_ toast: ToastData) {
        withMotion(.standard) { currentToast = toast }
        AccessibilityNotification.Announcement([toast.message, toast.action.map { String(localized: "\($0.title) is available at the top.") }]
            .compactMap(\.self).joined(separator: " ")).post()
        dismissTask = Task { [weak self] in
            try? await Task.sleep(for: toast.duration)
            guard !Task.isCancelled, let self, self.currentToast?.id == toast.id else { return }
            self.dismissCurrent()
        }
    }
}
