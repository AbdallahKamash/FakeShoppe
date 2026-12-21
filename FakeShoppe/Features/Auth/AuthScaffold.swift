//
//  AuthScaffold.swift
//  FakeShoppe
//

import SwiftUI

/// The layout of every sign-in screen (docs/redesign/auth-flow.html): the cobalt
/// band with the title and a short line under it, then the form on the ground.
/// The system back button sits on the band.
struct AuthScaffold<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        ScrollViewReader { scroller in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    band
                    content
                        .padding(.horizontal, Spacing.lg)
                        .padding(.top, Spacing.xl)
                        .padding(.bottom, Spacing.xxl)
                }
            }
            // When the keyboard comes up, bring the main button above it. The title
            // scrolls under the cobalt bar; a form that already fits doesn't move.
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                Task {
                    // Wait for the keyboard's safe area, or there is nothing to scroll past yet.
                    try? await Task.sleep(for: .milliseconds(100))
                    withMotion(.standard) { scroller.scrollTo(AuthPrimaryAction.id, anchor: .bottom) }
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .scrollBounceBehavior(.basedOnSize)
        .scrollEdgeEffectHidden(true, for: .top)
        .background(Color.ground)
        // The bar is the band's colour, so the title scrolls under solid cobalt
        // instead of colliding with the back button.
        .toolbarBackground(Color.brandBand, for: .navigationBar)
        .toolbarBackgroundVisibility(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private var band: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(title)
                .font(.screenTitle)
                .foregroundStyle(Color.onBrand)
                .accessibilityAddTraits(.isHeader)
                .fixedSize(horizontal: false, vertical: true)
            if let subtitle {
                Text(subtitle)
                    .font(.body)
                    .foregroundStyle(Color.onBrandSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.lg)
        .padding(.top, Spacing.sm)
        .padding(.bottom, Spacing.xl)
        .background {
            // Runs up under the navigation bar and the status bar, and stays filled
            // when the page is pulled down.
            UnevenRoundedRectangle(bottomLeadingRadius: Radius.band, bottomTrailingRadius: Radius.band, style: .continuous)
                .fill(Color.brandBand)
                .padding(.top, -1000)
        }
    }
}

/// Marks a screen's main button, so `AuthScaffold` can keep it above the keyboard.
enum AuthPrimaryAction {
    static let id = "auth-primary-action"
}

extension View {
    /// The auth screen's main button. The scaffold scrolls it into view, with a
    /// little room under it, when the keyboard opens.
    func authPrimaryAction() -> some View {
        padding(.bottom, Spacing.md)
            .id(AuthPrimaryAction.id)
            .padding(.bottom, -Spacing.md)
    }
}

#Preview {
    NavigationStack {
        AuthScaffold(title: "Create your account", subtitle: "Takes a minute. Your bag follows you to any device.") {
            Button("Create account") {}.buttonStyle(.primary)
        }
    }
}
