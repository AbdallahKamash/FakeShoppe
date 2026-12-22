//
//  ShopCommands.swift
//  FakeShoppe
//

import SwiftUI

extension FocusedValues {
    /// The router of the window in front, for keyboard shortcuts. Nil outside the shop.
    @Entry var router: Router?
}

/// Keyboard shortcuts on iPad: a key for each tab, listed when ⌘ is held.
struct ShopCommands: Commands {
    @FocusedValue(\.router) private var router

    var body: some Commands {
        CommandMenu("Go") {
            tab("Shop", .shop, "1")
            tab("Wishlist", .wishlist, "2")
            tab("Bag", .cart, "3")
            tab("Account", .profile, "4")
            tab("Search", .search, "f")
        }
    }

    private func tab(_ title: LocalizedStringKey, _ tab: HomeTab, _ key: KeyEquivalent) -> some View {
        Button(title) { router?.showTab(tab) }
            .keyboardShortcut(key)
            .disabled(router == nil)
    }
}
