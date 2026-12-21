//
//  Toast.swift
//  FakeShoppe
//

import SwiftUI

enum ToastType {
    case success, error, info

    var iconName: String {
        switch self {
        case .success: "checkmark.circle.fill"
        case .error: "exclamationmark.octagon.fill"
        case .info: "info.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .success: .success
        case .error: .danger
        case .info: .brand
        }
    }
}

/// An optional button on a toast, e.g. "Undo" or "View Bag".
struct ToastAction {
    let title: String
    let handler: @MainActor () -> Void
}

struct ToastData: Identifiable {
    let id = UUID()
    let message: String
    let type: ToastType
    var action: ToastAction? = nil

    /// Longer when there's a button to reach, and longer still for VoiceOver users.
    @MainActor
    var duration: Duration {
        var seconds = action == nil ? 3.0 : 5.0
        if UIAccessibility.isVoiceOverRunning { seconds += 3 }
        return .seconds(seconds)
    }
}

/// Shows one toast at a time and queues the rest, so a burst of messages
/// isn't lost. Every toast is announced to VoiceOver.
@MainActor
@Observable
final class ToastManager {
    static let shared = ToastManager()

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
        AccessibilityNotification.Announcement(toast.message).post()
        dismissTask = Task { [weak self] in
            try? await Task.sleep(for: toast.duration)
            guard !Task.isCancelled, let self, self.currentToast?.id == toast.id else { return }
            self.dismissCurrent()
        }
    }
}

/// Shows a toast from a view: `@Environment(\.toast) private var toast`, then
/// `toast("Saved", type: .success)`.
@MainActor
struct ShowToastAction {
    var manager: ToastManager?

    func callAsFunction(_ message: String, type: ToastType = .info, action: ToastAction? = nil) {
        (manager ?? .shared).show(message, type: type, action: action)
    }

    /// Feedback for controls whose feature isn't built yet. Every caller is
    /// scheduled for removal (docs/redesign/inventory.md).
    func comingSoon(_ feature: String) {
        callAsFunction("\(feature) is coming soon.")
    }
}

extension EnvironmentValues {
    @Entry var toast = ShowToastAction()
}

struct ToastView: View {
    let data: ToastData
    let onAction: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.md) {
            Image(systemName: data.type.iconName)
                .font(.title3)
                .foregroundStyle(data.type.tint)
                .accessibilityHidden(true)

            Text(data.message)
                .font(.subheadline)
                .foregroundStyle(Color.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)

            if let action = data.action {
                Button(action.title, action: onAction)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.brand)
                    .frame(minHeight: 44)
                    .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, Spacing.lg)
        .padding(.vertical, Spacing.md)
        .background(Color.surface, in: RoundedRectangle(Radius.xl))
        .overlay { RoundedRectangle(Radius.xl).strokeBorder(Color.hairline, lineWidth: 1) }
        .shadow(color: .black.opacity(0.12), radius: 24, y: 8)
        .accessibilityElement(children: .combine)
    }
}

struct GlobalToastModifier: ViewModifier {
    var manager = ToastManager.shared
    @State private var dragOffset: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .environment(\.toast, ShowToastAction(manager: manager))
            .overlay(alignment: .top) {
                if let toast = manager.currentToast {
                    ToastView(data: toast, onAction: manager.performAction)
                        .offset(y: min(dragOffset, 0))
                        .gesture(
                            DragGesture()
                                .onChanged { dragOffset = $0.translation.height }
                                .onEnded { value in
                                    if value.translation.height < -60 { manager.dismissCurrent() }
                                    dragOffset = 0
                                }
                        )
                        .accessibilityAction(named: "Dismiss") { manager.dismissCurrent() }
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                        .padding(.top, Spacing.sm)
                        .padding(.horizontal, Spacing.sm)
                        .id(toast.id)
                }
            }
            .animation(Motion.standard, value: manager.currentToast?.id)
    }
}

extension View {
    func addGlobalToastSupport() -> some View {
        modifier(GlobalToastModifier())
    }
}

#Preview {
    Color.ground
        .ignoresSafeArea()
        .addGlobalToastSupport()
        .onAppear {
            ToastManager.shared.show("Added Denim Shirt to your Bag.", type: .success,
                                     action: ToastAction(title: "View Bag") {})
            ToastManager.shared.show("You're offline.", type: .error)
        }
}
