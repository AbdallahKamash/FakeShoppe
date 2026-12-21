//
//  Route.swift
//  FakeShoppe
//

import Foundation

/// The top of the app. The sign-in area (Start or Welcome, with `AuthRoute`s pushed
/// on its own stack) or the homepage, where each tab has its own stack of `TabRoute`s.
nonisolated enum AppRoot: Hashable, Codable, Sendable {
    case start
    case welcome
    case homepage
}

/// A screen pushed in the sign-in area. Kept apart from `TabRoute`, so a sign-in
/// screen can never end up on a shopping tab's stack, or the other way round.
nonisolated enum AuthRoute: Hashable, Codable, Sendable {
    case signIn
    case createAccount
    case verifyEmail
    /// Carries the account's email, so the screen doesn't depend on whatever profile is loaded.
    case forgotPassword(email: String)
    case resetPassword
}

/// A screen pushed on one of the homepage's tabs. Codable, so each tab's history
/// can be saved and restored.
nonisolated enum TabRoute: Hashable, Codable, Sendable {
    /// A product page, by item id.
    case product(id: String)
    /// A grid of products: a collection, category or the flash sale.
    case products(GridSource)
    /// Privacy and data: shopping history, data export, deleting the account.
    case settings
    case photoCredits
    case orders
    case order(id: UUID)
    case addresses
    case toReview
    case editProfile
    case payment
    case notifications
    case appearance
    case help
    case legal(LegalText)
    case licenses

    /// Whether a saved route can be shown again after a relaunch. Products must still
    /// be in the catalog; screens that don't depend on data are always kept.
    func isRestorable(isKnownProduct: (String) -> Bool) -> Bool {
        switch self {
        case .product(let id): isKnownProduct(id)
        // An order that no longer loads says so on its own screen.
        default: true
        }
    }
}

/// Each tab's own history: switching tabs keeps it, signing in or out clears it.
nonisolated struct TabPaths: Hashable, Codable, Sendable {
    var shop: [TabRoute] = []
    var wishlist: [TabRoute] = []
    var cart: [TabRoute] = []
    var profile: [TabRoute] = []
    var search: [TabRoute] = []

    subscript(tab: HomeTab) -> [TabRoute] {
        get {
            switch tab {
            case .shop: shop
            case .wishlist: wishlist
            case .cart: cart
            case .profile: profile
            case .search: search
            }
        }
        set {
            switch tab {
            case .shop: shop = newValue
            case .wishlist: wishlist = newValue
            case .cart: cart = newValue
            case .profile: profile = newValue
            case .search: search = newValue
            }
        }
    }

    /// Keeps only the routes `isValid` accepts, for example products still in the catalog.
    func filtered(_ isValid: (TabRoute) -> Bool) -> TabPaths {
        var result = TabPaths()
        for tab in HomeTab.allCases { result[tab] = self[tab].filter(isValid) }
        return result
    }
}
