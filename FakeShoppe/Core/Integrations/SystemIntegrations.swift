//
//  SystemIntegrations.swift
//  FakeShoppe
//

import SwiftUI

/// Keeps what lives outside the app (widgets, the Live Activity, Spotlight) in step with it.
struct SystemIntegrations: ViewModifier {
    @Environment(ShopStore.self) private var shop
    @Environment(OrderStore.self) private var orders
    @Environment(FlashSaleStore.self) private var flashSale
    let account: AccountStores
    @Environment(\.scenePhase) private var scenePhase

    /// Before the stored session is known, an empty order list says nothing.
    private var isReady: Bool { account.session.authState != .loading }

    private struct OrdersKey: Equatable {
        let isReady: Bool
        let orders: [Order]
    }

    private struct SnapshotKey: Equatable {
        let isReady: Bool
        let snapshot: WidgetSnapshot
    }

    func body(content: Content) -> some View {
        let snapshot = WidgetSync.snapshot(shop: shop, favorites: account.profiles.profile.favoriteCategories, orders: orders.orders, sale: flashSale.sale)
        content
            .task(id: SnapshotKey(isReady: isReady, snapshot: snapshot)) {
                guard isReady else { return }
                await WidgetSync.write(snapshot)
            }
            .task(id: OrdersKey(isReady: isReady, orders: orders.orders)) {
                // Orders still loading must not end the activity of one that is on its way.
                guard isReady, account.session.currentUser == nil || orders.state.value != nil else { return }
                await OrderActivities.update(with: orders.orders)
                await SpotlightIndex.index(orders.orders)
            }
            .task { await SpotlightIndex.index(Catalog.all) }
            .onChange(of: account.session.currentUser?.id) { old, new in
                // Hearts tapped by the previous account must not reach the next one.
                if old != nil, old != new { SharedStore.group?.clear() }
            }
            .onChange(of: scenePhase == .active && isReady, initial: true) { _, isActive in
                if isActive { WidgetSync.takeHearts(into: shop) }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .background { BackgroundRefresh.schedule() }
            }
    }
}
