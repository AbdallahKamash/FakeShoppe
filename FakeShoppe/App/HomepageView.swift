//
//  HomepageView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 10/12/2025.
//

import SwiftUI

struct HomepageView: View {
    @Environment(Router.self) private var router
    @Environment(ShopStore.self) private var shop

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.selectedTab) {
            Tab("Shop", systemImage: "house", value: HomeTab.shop) {
                ShopView()
            }

            Tab("Wishlist", systemImage: "heart", value: HomeTab.wishlist) {
                WishlistView()
            }

            Tab("Cart", systemImage: "cart", value: HomeTab.cart) {
                CartView()
            }
            // Shows the number of units in the cart; a zero badge is hidden.
            .badge(shop.cartCount)

            Tab("Profile", systemImage: "person.crop.circle", value: HomeTab.profile) {
                ProfileView()
            }

            // The search role places Search apart from the other tabs, as iOS does.
            Tab("Search", systemImage: "magnifyingglass", value: HomeTab.search, role: .search) {
                SearchView()
            }
        }
    }
}

#Preview {
    HomepageView().previewEnvironment()
}
