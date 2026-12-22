//
//  FakeShoppeApp.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

@main
struct FakeShoppeApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate
    /// App-wide data, shared by every window: the account and the bag.
    @State private var account: AccountStores
    @State private var shop: ShopStore
    @State private var flashSale: FlashSaleStore
    @State private var services: ShopServices
    @State private var orders: OrderStore

    init() {
        let environment = AppEnvironment.forLaunch()
        _account = State(initialValue: environment.makeAccountStores())
        _shop = State(initialValue: environment.makeShopStore())
        _flashSale = State(initialValue: environment.makeFlashSaleStore())
        _services = State(initialValue: environment.makeServices())
        _orders = State(initialValue: environment.makeOrderStore())
        account.coordinator.willSignOut = { await PushRegistration.shared.stop() }
        KeyboardWatch.start()
        LargeTitleFont.install()
        ShopTips.configure()
    }

    var body: some Scene {
        WindowGroup {
            AppWindow(account: account)
                .environment(shop)
                .environment(services)
                .environment(orders)
                .environment(flashSale)
                .environment(\.flashSale, flashSale.sale)
                .onChange(of: flashSale.sale, initial: true) { _, sale in shop.flashSale = sale }
                .task { await flashSale.run() }
                // Once the stored session is known; signing out forgets the orders.
                .task(id: account.session.authState) {
                    guard account.session.authState != .loading else { return }
                    if account.session.currentUser == nil { shop.sessionEnded() }
                    await orders.follow(userID: account.session.currentUser?.id)
                }
                // Keeps the bag in step with the signed-in account; signing out
                // (Settings) clears it on the device.
                .task(id: account.session.currentUser?.id) {
                    if let userId = account.session.currentUser?.id {
                        await shop.connect(userId: userId)
                    }
                }
        }
        .commands { ShopCommands() }
        .backgroundTask(.appRefresh(BackgroundRefresh.id)) { await refreshInBackground() }
    }

    /// Brings the orders and the sale up to date for the widgets while the app is closed.
    private func refreshInBackground() async {
        BackgroundRefresh.schedule()
        _ = await flashSale.refresh()
        if account.session.currentUser != nil { await orders.load() }
        let snapshot = WidgetSync.snapshot(shop: shop, favorites: account.profiles.profile.favoriteCategories, orders: orders.orders, sale: flashSale.sale)
        await WidgetSync.write(snapshot)
        if orders.state.value != nil { await OrderActivities.update(with: orders.orders) }
    }
}
