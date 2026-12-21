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
                photos
                    .overlay(alignment: .bottom) {
                        Sticker(text: "Order placed")
                            .scaleEffect(2)
                            .rotationEffect(.degrees(-6))
                            // The sticker is pressed onto the order, once.
                            .scaleEffect(isStamped || reduceMotion ? 1 : 1.8)
                            .opacity(isStamped ? 1 : 0)
                            .offset(y: Spacing.sm)
                    }
                    .padding(.top, Spacing.xxl)
                    .padding(.bottom, Spacing.lg)
                    .accessibilityHidden(true)
                VStack(spacing: Spacing.sm) {
                    Text("Thank you!")
                        .font(.display)
                        .tracking(-1)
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
            OrderActivities.start(for: order)
            canAskForNotifications = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .notDetermined
        }
    }

    /// What was ordered, dealt out like cards.
    private var photos: some View {
        let items = Array((order.items ?? []).compactMap { $0.productId.flatMap(Catalog.item(id:)) }.prefix(3))
        return ZStack {
            ForEach(items.indices, id: \.self) { index in
                let place = Double(index) - Double(items.count - 1) / 2
                ProductImage(item: items[index], cornerRadius: Radius.xl)
                    .frame(width: 150, height: 188)
                    .overlay { RoundedRectangle(Radius.xl).strokeBorder(Color.onBrand, lineWidth: 4) }
                    .rotationEffect(.degrees(isStamped || reduceMotion ? place * 10 : 0))
                    .offset(x: isStamped || reduceMotion ? place * 74 : 0, y: abs(place) * 14)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 210)
    }

    private func askForNotifications() async {
        let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])) ?? false
        canAskForNotifications = false
        try? await profiles.update(ProfileChanges(notificationsOptIn: granted))
    }
}
