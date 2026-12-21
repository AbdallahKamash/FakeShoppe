//
//  OrdersView.swift
//  FakeShoppe
//

import SwiftUI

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
                        section("On the way", active)
                        section("Past orders", past)
                    }
                    .padding(Spacing.lg)
                }
                .refreshable { await store.load() }
            } else if let message = store.state.errorMessage {
                ErrorStateView(title: "Couldn't load your orders", message: message) { await store.load() }
            } else if store.state.isLoading {
                ProgressView().controlSize(.large).frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityLabel("Loading orders")
            } else {
                EmptyStateView(title: "No orders yet", systemImage: "shippingbox",
                               message: "When you place an order, you can follow it here.",
                               actionTitle: "Start Shopping") { router.showTab(.shop) }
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
