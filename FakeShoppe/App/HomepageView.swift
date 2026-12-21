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
        // Selecting goes through the router, so tapping the open tab goes back to its first screen.
        let selection = Binding(get: { router.selectedTab }, set: { router.select($0) })
        TabView(selection: selection) {
            Tab("Shop", systemImage: "house", value: HomeTab.shop) {
                stack(for: .shop) { ShopView() }
            }

            Tab("Wishlist", systemImage: "heart", value: HomeTab.wishlist) {
                stack(for: .wishlist) { WishlistView() }
            }

            Tab("Cart", systemImage: "cart", value: HomeTab.cart) {
                stack(for: .cart) { CartView() }
            }
            // Shows the number of units in the cart; a zero badge is hidden.
            .badge(shop.cartCount)

            Tab("Profile", systemImage: "person.crop.circle", value: HomeTab.profile) {
                stack(for: .profile) { ProfileView() }
            }

            // The search role places Search apart from the other tabs, as iOS does.
            Tab("Search", systemImage: "magnifyingglass", value: HomeTab.search, role: .search) {
                stack(for: .search) { SearchView() }
            }
        }
    }

    /// A tab's own navigation stack, bound to its history in the router.
    private func stack<Content: View>(for tab: HomeTab, @ViewBuilder content: () -> Content) -> some View {
        @Bindable var router = router
        return NavigationStack(path: $router.tabPaths[tab]) {
            content()
                .navigationDestination(for: TabRoute.self) { route in
                    screen(for: route)
                }
        }
    }

    @ViewBuilder
    private func screen(for route: TabRoute) -> some View {
        switch route {
        case .product(let id):
            if let item = shop.catalog.item(id: id) {
                ProductDetailView(item: item)
            } else {
                ContentUnavailableView("Item not found", systemImage: "shippingbox",
                                       description: Text("This product is no longer available."))
            }
        case .settings:
            SettingsView()
        }
    }
}

#Preview {
    HomepageView().previewEnvironment()
}
