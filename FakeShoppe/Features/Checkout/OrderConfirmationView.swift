//
//  OrderConfirmationView.swift
//  FakeShoppe
//

import SwiftUI
import UserNotifications

/// The order is placed: its number, when it arrives, and where to go next.
struct OrderConfirmationView: View {
    let order: Order
    @Environment(Router.self) private var router
    @Environment(ProfileStore.self) private var profiles
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isStamped = false
    @State private var canAskForNotifications = false
    @AccessibilityFocusState private var isTitleFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.xl) {
                Sticker(text: "Order placed")
                    .scaleEffect(2)
                    .rotationEffect(.degrees(-6))
                    // The sticker is pressed onto the bag, once.
                    .scaleEffect(isStamped || reduceMotion ? 1 : 1.6)
                    .opacity(isStamped ? 1 : 0)
                    .padding(.top, Spacing.xxl * 2)
                    .padding(.bottom, Spacing.lg)
                    .accessibilityHidden(true)
                VStack(spacing: Spacing.sm) {
                    Text("Thank you!")
                        .font(.hero)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($isTitleFocused)
                    Text("Order \(order.number)").font(.title3.weight(.semibold))
                    if let delivery = order.delivery {
                        Text("\(delivery == .pickup ? "Ready" : "Arrives") \(delivery.estimateText(from: order.placedAt))")
                    }
                    Text("This is a demo, so nothing was charged and nothing will be sent. You can still follow the order as if it were real.")
                        .font(.footnote)
                }
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.onBrand)

                VStack(spacing: Spacing.sm) {
                    Button("Track Order") {
                        dismiss()
                        router.showTab(.profile)
                        router.push(.order(id: order.id))
                    }
                    .buttonStyle(.onBand)
                    if canAskForNotifications {
                        Button("Tell Me When It Ships") { Task { await askForNotifications() } }
                            .buttonStyle(.onBandText)
                    }
                    Button("Keep Shopping") {
                        dismiss()
                        router.showTab(.shop)
                    }
                    .buttonStyle(.onBandText)
                }
            }
            .padding(Spacing.lg)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.brandBand.ignoresSafeArea())
        .sensoryFeedback(.success, trigger: isStamped)
        .task {
            withAnimation(reduceMotion ? nil : Motion.emphasized.animation.delay(0.15)) { isStamped = true }
            isTitleFocused = true
            canAskForNotifications = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .notDetermined
        }
    }

    private func askForNotifications() async {
        let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])) ?? false
        canAskForNotifications = false
        try? await profiles.update(ProfileChanges(notificationsOptIn: granted))
    }
}
