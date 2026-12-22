//
//  OrderDetailView.swift
//  FakeShoppe
//

import SwiftUI
import os

struct OrderDetailView: View {
    let orderID: UUID

    @Environment(OrderStore.self) private var store
    @Environment(ShopServices.self) private var services
    @Environment(ShopStore.self) private var shop
    @Environment(Router.self) private var router
    @Environment(\.toast) private var toast
    @Environment(\.openURL) private var openURL
    @State private var events: [OrderEvent] = []

    var body: some View {
        Group {
            if let order = store.order(id: orderID) {
                content(order)
                    .userActivity(ShopUserActivity.viewOrder) { activity in
                        ShopUserActivity.fill(activity, title: String(localized: "Order \(order.number)"), link: ShopLink.order(order.id), isPublicProduct: false)
                    }
            } else if store.state.isLoading || store.state == .idle {
                ProgressView().controlSize(.large).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let message = store.state.errorMessage {
                ErrorStateView(title: String(localized: "Couldn't load this order"), message: message) { await store.load() }
            } else {
                EmptyStateView(title: String(localized: "Order not found"), systemImage: "shippingbox",
                               message: String(localized: "It isn't in the account you're signed in to."),
                               actionTitle: String(localized: "See Your Orders")) {
                    router.showTab(.profile)
                    router.push(.orders)
                }
            }
        }
        .background(Color.ground)
        .navigationTitle(store.order(id: orderID).map { "Order \($0.number)" } ?? "Order")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: store.order(id: orderID)?.status) { await loadEvents() }
    }

    private func loadEvents() async {
        do {
            events = try await services.orders.events(of: orderID)
        } catch {
            // The timeline then only shows the dates the order itself carries.
            Logger.app.error("Loading the order's history failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func content(_ order: Order) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(order.status.title).font(.hero).accessibilityAddTraits(.isHeader)
                    Text(order.statusDetail).foregroundStyle(Color.textSecondary)
                }
                OrderTimeline(order: order, events: events)
                card(String(localized: "Items")) {
                    ForEach(order.items ?? [], id: \.line) { line in
                        if let item = line.productId.flatMap(Catalog.item(id:)) {
                            Button { router.push(.product(id: item.id)) } label: {
                                ProductRow(item: item, detail: detail(line), price: Money.text(line.priceCents * line.quantity))
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        } else {
                            // The product is gone from the shop; the order still says what it was.
                            LabeledContent(line.name, value: Money.text(line.priceCents * line.quantity))
                        }
                    }
                }
                if let address = order.address {
                    card(order.isPickup ? String(localized: "Pickup") : String(localized: "Delivery")) {
                        Text(address.name).font(.callout.weight(.semibold))
                        Text(address.oneLine)
                    }
                }
                card(String(localized: "Payment")) {
                    if let label = order.paymentLabel { Text(label) }
                    row(String(localized: "Subtotal"), order.subtotalCents)
                    if order.discountCents > 0 { row(String(localized: "Code \(order.promoCode ?? "")"), -order.discountCents) }
                    row(String(localized: "Delivery"), order.shippingCents)
                    row(String(localized: "Total"), order.totalCents).font(.headline)
                }
                VStack(spacing: Spacing.sm) {
                    Button("Buy Again") { buyAgain(order) }.buttonStyle(.primary)
                    Button("Get Help") { getHelp(order) }.buttonStyle(.secondary)
                }
            }
            .padding(Spacing.lg)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .refreshable {
            await store.load()
            await loadEvents()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: Receipt(order: order), preview: SharePreview(String(localized: "Receipt \(order.number)"))) {
                    Label("Share Receipt", systemImage: "square.and.arrow.up")
                }
            }
        }
    }

    private func detail(_ line: OrderItem) -> String {
        [line.variant?.label, String(localized: "Qty \(line.quantity)")].compactMap(\.self).joined(separator: " · ")
    }

    private func row(_ title: String, _ cents: Int) -> some View {
        LabeledContent(title) { Text(cents < 0 ? "−" + Money.text(-cents) : cents == 0 ? String(localized: "Free") : Money.text(cents)).monospacedDigit() }
            .foregroundStyle(Color.textPrimary)
    }

    private func card(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(title).font(.section).accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: Spacing.sm, content: content)
                .font(.callout)
                .padding(Spacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.surface, in: RoundedRectangle(Radius.lg))
        }
    }

    /// Adds what is still sold, in the same sizes and amounts.
    private func buyAgain(_ order: Order) {
        let added = shop.addAgain(order.items ?? [])
        guard added > 0 else {
            toast(String(localized: "These items are no longer sold."), type: .error)
            return
        }
        toast(added == order.unitCount ? String(localized: "Added to your bag.") : String(localized: "Added what we still have to your bag."), type: .success,
              action: ToastAction(title: String(localized: "View Bag")) { router.showTab(.cart) })
    }

    private func getHelp(_ order: Order) {
        guard let url = Support.mailURL(subject: "Help with order \(order.number)") else { return }
        openURL(url) { accepted in
            if !accepted { toast(String(localized: "Set up Mail to write to us at \(Support.email).")) }
        }
    }
}
