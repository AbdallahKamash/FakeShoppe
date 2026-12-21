//
//  AppButtonStyle.swift
//  FakeShoppe
//

import SwiftUI

/// The app's button family (see DESIGN.md → Components).
///
/// ```swift
/// Button("Add to Bag", action: add)
///     .buttonStyle(.primary)
///     .isLoading(isAdding)
/// ```
///
/// - `primary`: filled cobalt pill; the one main action on a screen.
/// - `secondary`: cobalt outline pill; an alternative action.
/// - `tertiary`: text only; cancel, back and other quiet actions.
/// - `destructive`: red outline pill; actions that remove something.
///
/// Disabled buttons switch to neutral colours (no opacity tricks), and a loading
/// button keeps its size, shows a spinner and ignores taps.
struct AppButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, tertiary, destructive }

    let kind: Kind

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isButtonLoading) private var isLoading

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(kind == .tertiary ? .body : .body.weight(.semibold))
            .multilineTextAlignment(.center)
            .opacity(isLoading ? 0 : 1)
            .overlay {
                if isLoading {
                    ProgressView().tint(foreground)
                }
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.sm)
            .frame(maxWidth: .infinity, minHeight: kind == .tertiary ? 44 : 52)
            .foregroundStyle(foreground)
            .background(background, in: Capsule())
            .overlay {
                if let border {
                    Capsule().strokeBorder(border, lineWidth: 1.5)
                }
            }
            .contentShape(Capsule())
            .scaleEffect(configuration.isPressed && kind != .tertiary ? 0.97 : 1)
            .opacity(configuration.isPressed && kind == .tertiary ? 0.6 : 1)
            .animation(Motion.quick, value: configuration.isPressed)
            .accessibilityValue(isLoading ? Text("Loading") : Text(""))
    }

    /// Loading buttons keep their enabled colours, even though taps are ignored.
    private var looksEnabled: Bool { isEnabled || isLoading }

    private var foreground: Color {
        guard looksEnabled else { return .textSecondary }
        switch kind {
        case .primary: return .onBrandTint
        case .secondary, .tertiary: return .brand
        case .destructive: return .danger
        }
    }

    private var background: Color {
        switch kind {
        case .primary: looksEnabled ? .brand : .surfaceSunken
        case .secondary, .tertiary, .destructive: .clear
        }
    }

    private var border: Color? {
        switch kind {
        case .primary, .tertiary: nil
        case .secondary: looksEnabled ? .brand : .hairline
        case .destructive: looksEnabled ? .danger : .hairline
        }
    }
}

extension ButtonStyle where Self == AppButtonStyle {
    static var primary: AppButtonStyle { AppButtonStyle(kind: .primary) }
    static var secondary: AppButtonStyle { AppButtonStyle(kind: .secondary) }
    static var tertiary: AppButtonStyle { AppButtonStyle(kind: .tertiary) }
    static var destructive: AppButtonStyle { AppButtonStyle(kind: .destructive) }
}

extension EnvironmentValues {
    @Entry var isButtonLoading = false
}

extension View {
    /// Shows a spinner in place of the button label and ignores taps while `loading`.
    func isLoading(_ loading: Bool) -> some View {
        environment(\.isButtonLoading, loading)
            .allowsHitTesting(!loading)
    }
}

#Preview("Buttons") {
    VStack(spacing: Spacing.md) {
        Button("Add to Bag") {}.buttonStyle(.primary)
        Button("Add to Bag") {}.buttonStyle(.primary).isLoading(true)
        Button("Add to Bag") {}.buttonStyle(.primary).disabled(true)
        Button("View Bag") {}.buttonStyle(.secondary)
        Button("Cancel") {}.buttonStyle(.tertiary)
        Button("Delete Account") {}.buttonStyle(.destructive)
    }
    .padding()
    .background(Color.ground)
}
