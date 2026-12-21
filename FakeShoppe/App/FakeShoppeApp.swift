//
//  FakeShoppeApp.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

@main
struct FakeShoppeApp: App {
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
        KeyboardWatch.start()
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
    }
}
