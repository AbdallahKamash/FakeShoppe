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

    init() {
        let environment = AppEnvironment.forLaunch()
        _account = State(initialValue: environment.makeAccountStores())
        _shop = State(initialValue: environment.makeShopStore())
    }

    var body: some Scene {
        WindowGroup {
            AppWindow(account: account)
                .environment(shop)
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
