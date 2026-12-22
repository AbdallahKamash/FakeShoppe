//
//  DebugLaunch.swift
//  FakeShoppe
//

import Foundation

/// Debug-only launch hook: opens one screen with demo data, without signing in.
///
/// Used to capture screenshots and by UI tests. Pass it as a launch argument,
/// for example `-DebugScreen shop` (`xcrun simctl launch <device> <bundle> -DebugScreen shop`).
/// Screens: start, signIn, signInReturning, createAccount, verifyEmail, forgotPassword,
/// resetPassword, welcome, shop, search, wishlist, cart, profile, settings, product,
/// gallery (the design-system gallery).
/// Always `nil` in Release builds.
///
/// `-DebugSearch "navy hoodie"` with `-DebugScreen search` types that into Search.
///
/// `-DebugOffline YES` makes the app act as if it had no network, to check the
/// offline banner without airplane mode. It works alone or with `-DebugScreen`.
enum DebugLaunch {
    nonisolated static var screen: String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "DebugScreen")
        #else
        nil
        #endif
    }

    /// Whether to report the network as offline (`-DebugOffline YES`). Always false in Release.
    static var forcesOffline: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "DebugOffline")
        #else
        false
        #endif
    }

    static let demoProfile = Profile(
        id: "",
        name: "Ada Lovelace",
        email: "ada@example.com",
        avatarPath: nil,
        firstTime: false,
        verified: true
    )

    /// Who the shop's screens are signed in as.
    static let demoUser = AuthUser(id: "demo-ada", email: demoProfile.email, isEmailConfirmed: true, name: demoProfile.name)

    private static let tabs: [String: HomeTab] = [
        "shop": .shop, "search": .search, "wishlist": .wishlist,
        "cart": .cart, "profile": .profile, "settings": .profile, "product": .shop,
    ]

    static func isShopScreen(_ screen: String) -> Bool { tabs[screen] != nil }

    /// Fills the cart, wishlist and history so the shopping screens aren't empty.
    @MainActor
    static func seed(_ shop: ShopStore) {
        shop.reset()
        for id in ["item4", "item6", "item11"] { shop.addToCart(id, variant: firstInStock(id)) }
        shop.addToCart("item4", variant: firstInStock("item4"))
        // Saved before the sale began, so a price drop shows.
        let sale = shop.flashSale
        shop.flashSale.isRunning = false
        for id in ["item2", "item13", "item56", "item7"] { shop.toggleWishlist(id) }
        shop.flashSale = sale
        for id in ["item1", "item12", "item8", "item3", "item9"] { shop.markViewed(id) }
    }

    private static func firstInStock(_ id: String) -> ItemVariant? {
        Catalog.details(of: id).variants.first { $0.stock > 1 }?.variant
    }

    /// Sets up the router, profile and shop for `screen`. Returns false for an unknown name.
    @MainActor
    static func prepare(_ screen: String, router: Router, profiles: ProfileStore, shop: ShopStore) -> Bool {
        profiles.profile = demoProfile
        seed(shop)

        let authScreens: [String: AuthRoute] = [
            "signIn": .signIn,
            "createAccount": .createAccount,
            "verifyEmail": .verifyEmail,
            "forgotPassword": .forgotPassword(email: demoProfile.email),
        ]
        switch (screen, authScreens[screen], tabs[screen]) {
        case ("start", _, _):
            router.replaceWith(.start)
        case ("welcome", _, _):
            router.replaceWith(.welcome)
        case ("signInReturning", _, _):
            // Someone signed in here before and has signed out since.
            profiles.profile = Profile(id: "demo-ada", name: demoProfile.name, email: demoProfile.email,
                                       avatarPath: nil, firstTime: false, verified: true)
            profiles.clear()
            router.replaceWith(.start)
            router.push(.signIn)
        case ("resetPassword", _, _):
            router.replaceWith(.start)
            router.showOnTopOfRoot(.resetPassword)
        case (_, let route?, _):
            router.replaceWith(.start)
            router.push(route)
        case (let name, _, let tab?):
            router.replaceWith(.homepage)
            router.selectedTab = tab
            if name == "product" { router.push(.product(id: "item4")) }
            if name == "settings" { router.push(.settings) }
            // `-DebugSearch "navy hoodie"` opens Search with that typed.
            if name == "search" { router.searchQuery = UserDefaults.standard.string(forKey: "DebugSearch") ?? "" }
        default:
            return false
        }
        return true
    }
}
