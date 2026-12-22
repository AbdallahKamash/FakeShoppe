//
//  WelcomeView.swift
//  FakeShoppe
//

import SwiftUI
import UserNotifications

/// Onboarding for a new account (step 5.13): what they shop for, then order
/// updates, then the Shop. Every step can be skipped; skipping still finishes.
struct WelcomeView: View {
    private enum Step: Int, CaseIterable { case categories, notifications }

    @Environment(\.toast) private var toast
    @Environment(Router.self) private var router
    @Environment(ProfileStore.self) private var profiles
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var model = WelcomeModel()
    @State private var step = Step.categories
    @State private var isAsking = false
    @AccessibilityFocusState private var isTitleFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch step {
                case .categories: categoriesStep
                case .notifications: notificationsStep
                }
            }
            .transition(reduceMotion ? .opacity : .asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)))
            .frame(maxHeight: .infinity, alignment: .top)

            footer
        }
        // VoiceOver moves to the new step's title.
        .onChange(of: step) { isTitleFocused = true }
        .background(Color.ground)
        .toolbar {
            if step == .notifications {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Back", systemImage: "chevron.backward") { withMotion(.standard) { step = .categories } }
                        .disabled(isAsking || model.state.isLoading)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Skip") { finish(notificationsOptIn: nil) }
                    .disabled(model.state.isLoading)
                    .accessibilityHint("Finishes setup and opens the Shop")
            }
        }
    }

    // MARK: Steps

    private var categoriesStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                header(title: String(localized: "What are you shopping for?"),
                       subtitle: String(localized: "Pick a few. We'll put them first in Picked for you."))
                ChipFlow(spacing: Spacing.sm) {
                    ForEach(Catalog.categories, id: \.self) { category in
                        CategoryChip(title: category.localizedTerm, isOn: model.isPicked(category)) {
                            withMotion(.quick) { model.toggle(category) }
                        }
                    }
                }
            }
            .padding(Spacing.lg)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var notificationsStep: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                Image(systemName: "shippingbox.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(Color.brand)
                    .frame(width: 120, height: 120)
                    .background(Color.brandSoft, in: Circle())
                    .padding(.top, Spacing.xl)
                    .accessibilityHidden(true)
                header(title: String(localized: "Know when it's on its way"),
                       subtitle: String(localized: "We'll only tell you about your orders: packed, shipped, delivered. Never ads."),
                       alignment: .center)
                orderPreview
            }
            .padding(Spacing.lg)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    /// What a notification will look like, so the ask is concrete.
    private var orderPreview: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: "bag.fill")
                .foregroundStyle(Color.onBrand)
                .frame(width: 40, height: 40)
                .background(Color.brand, in: RoundedRectangle(Radius.sm))
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("Order FS-10482 shipped").font(.subheadline.weight(.semibold))
                Text("It arrives Thursday.").font(.subheadline).foregroundStyle(Color.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(Spacing.md)
        .background(Color.surface, in: RoundedRectangle(Radius.lg))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Example: Order FS-10482 shipped. It arrives Thursday.")
    }

    private func header(title: String, subtitle: String, alignment: HorizontalAlignment = .leading) -> some View {
        VStack(alignment: alignment, spacing: Spacing.sm) {
            Text(title)
                .font(.screenTitle)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($isTitleFocused)
            Text(subtitle)
                .font(.body)
                .foregroundStyle(Color.textSecondary)
        }
        .multilineTextAlignment(alignment == .center ? .center : .leading)
        .frame(maxWidth: .infinity, alignment: alignment == .center ? .center : .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Footer

    private var footer: some View {
        VStack(spacing: Spacing.sm) {
            PageDots(count: Step.allCases.count, current: step.rawValue)
                .padding(.bottom, Spacing.xs)
            switch step {
            case .categories:
                Button(model.favorites.isEmpty ? "Continue" : "Continue with \(model.favorites.count)") {
                    withMotion(.standard) { step = .notifications }
                }
                .buttonStyle(.primary)
            case .notifications:
                Button("Turn on notifications", action: askForNotifications)
                    .buttonStyle(.primary)
                    .isLoading(isAsking || model.state.isLoading)
                Button("Not now") { finish(notificationsOptIn: false) }
                    .buttonStyle(.tertiary)
                    .disabled(model.state.isLoading)
            }
        }
        .frame(maxWidth: 480)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Spacing.lg)
        .padding(.bottom, Spacing.md)
    }

    // MARK: Actions

    /// The system prompt appears only now, after the reason was explained.
    private func askForNotifications() {
        isAsking = true
        Task {
            let granted = (try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])) ?? false
            isAsking = false
            finish(notificationsOptIn: granted)
        }
    }

    private func finish(notificationsOptIn: Bool?) {
        Task {
            if await model.finish(notificationsOptIn: notificationsOptIn, using: profiles) {
                router.replaceWith(.homepage)
            } else {
                toast.failure(model.state)
            }
        }
    }
}

#Preview {
    NavigationStack { WelcomeView() }.previewEnvironment()
}
