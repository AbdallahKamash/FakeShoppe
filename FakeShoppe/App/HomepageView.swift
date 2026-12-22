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

            Tab(value: HomeTab.cart) {
                stack(for: .cart) { CartView() }
            } label: {
                // The signature of the shop: the bag fills up as you do.
                Label { Text("Bag") } icon: { BagIcon.image(count: shop.cartCount) }
            }
            // Shows the number of units in the cart; a zero badge is hidden.
            .badge(shop.cartCount)
            // VoiceOver reads "Bag, 3 items" rather than a bare number.
            .accessibilityValue(CartBadge.accessibilityValue(count: shop.cartCount))

            Tab("Account", systemImage: "person.crop.circle", value: HomeTab.profile) {
                stack(for: .profile) { ProfileView() }
            }

            // The search role places Search apart from the other tabs, as iOS does.
            Tab("Search", systemImage: "magnifyingglass", value: HomeTab.search, role: .search) {
                stack(for: .search) { SearchView() }
            }
        }
        // The Liquid Glass bar shrinks while scrolling down, giving the content more room,
        // and comes back on scrolling up.
        .tabBarMinimizeBehavior(.onScrollDown)
        // A tab bar on iPhone; on iPad the tabs can turn into a sidebar. This follows the
        // size class, so iPad split view at a narrow width gets the tab bar again.
        .tabViewStyle(.sidebarAdaptable)
        .focusedSceneValue(\.router, router)
        .onAppear { LaunchTime.firstScreenAppeared() }
    }

    /// A tab's own navigation stack, bound to its history in the router.
    private func stack<Content: View>(for tab: HomeTab, @ViewBuilder content: () -> Content) -> some View {
        TabStack(tab: tab, content: content())
    }
}

/// A tab's navigation stack, bound to its history in the router, with the namespace its
/// cards and product pages share for the zoom.
private struct TabStack<Content: View>: View {
    let tab: HomeTab
    let content: Content
    @Environment(Router.self) private var router
    @Environment(ShopStore.self) private var shop
    @Namespace private var zoom

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.tabPaths[tab]) {
            content
                .navigationDestination(for: TabRoute.self) { route in
                    screen(for: route)
                        .environment(\.zoomNamespace, zoom)
                }
        }
        .environment(\.zoomNamespace, zoom)
    }

    @ViewBuilder
    private func screen(for route: TabRoute) -> some View {
        switch route {
        case .product(let id):
            if let item = shop.catalog.item(id: id) {
                ProductDetailView(item: item)
                    .zoomDestination(from: router.zoomSources[id], in: zoom)
            } else {
                ContentUnavailableView("Item not found", systemImage: "shippingbox",
                                       description: Text("This product is no longer available."))
                    .navigationTitle("Not Found")
            }
        case .products(let source):
            ProductGridView(source: source)
        case .orders: OrdersView()
        case .order(let id): OrderDetailView(orderID: id)
        case .addresses: AddressesView()
        case .toReview: ToReviewView()
        case .editProfile: EditProfileView()
        case .payment: PaymentInfoView()
        case .notifications: NotificationSettingsView()
        case .appearance: AppearanceView()
        case .help: HelpView()
        case .legal(let text): LegalTextView(text: text)
        case .licenses: LicensesView()
        case .settings:
            SettingsView()
        case .photoCredits:
            PhotoCreditsView()
        }
    }
}

/// What VoiceOver says for the Cart tab's badge.
nonisolated enum CartBadge {
    /// "1 item" or "3 items"; empty when the cart is empty, as the badge is hidden then.
    static func accessibilityValue(count: Int) -> String {
        guard count > 0 else { return "" }
        return String(localized: "\(count) items")
    }
}

#Preview {
    HomepageView().previewEnvironment()
}
