//
//  OrdersView.swift
//  FakeShoppe
//

import SwiftUI
import TipKit

struct OrdersView: View {
    @Environment(OrderStore.self) private var store
    @Environment(Router.self) private var router

    private var active: [Order] { store.orders.filter(\.status.isActive) }
    private var past: [Order] { store.orders.filter { !$0.status.isActive } }

    var body: some View {
        Group {
            if !store.orders.isEmpty {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: Spacing.xl) {
                        if !active.isEmpty { TipView(ShopTips.Widgets()).shopTipStyle() }
                        section(String(localized: "On the way"), active)
                        section(String(localized: "Past orders"), past)
                    }
                    .padding(Spacing.lg)
                }
                .refreshable { await store.load() }
            } else if let message = store.state.errorMessage {
                ErrorStateView(title: String(localized: "Couldn't load your orders"), message: message) { await store.load() }
            } else if store.state.isLoading {
                ProgressView().controlSize(.large).frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityLabel("Loading orders")
            } else {
                EmptyStateView(title: String(localized: "No orders yet"), systemImage: "shippingbox",
                               message: String(localized: "When you place an order, you can follow it here."),
                               actionTitle: String(localized: "Start Shopping")) { router.showTab(.shop) }
            }
        }
        .background(Color.ground)
        .navigationTitle("Orders")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func section(_ title: String, _ orders: [Order]) -> some View {
        if !orders.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.md) {
                Text(title).font(.section).accessibilityAddTraits(.isHeader)
                ForEach(orders) { order in
                    NavigationLink(value: TabRoute.order(id: order.id)) {
                        OrderCard(orderNumber: order.number, status: order.status.title,
                                  statusDetail: "\(order.statusDetail) · \(Money.text(order.totalCents))",
                                  isComplete: order.status == .delivered, items: order.products)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

#Preview {
    NavigationStack { OrdersView() }.previewEnvironment()
}
