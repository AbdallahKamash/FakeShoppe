//
//  ShopStore.swift
//  FakeShoppe
//

import Foundation
import Observation

/// One product in the cart and how many of it.
struct CartLine: Codable, Hashable, Identifiable {
    let itemID: String
    var quantity: Int

    var id: String { itemID }
}

/// Cart, wishlist and recently viewed items, saved on the device.
///
/// Uses Observation (no SwiftUI or Combine), so it can be unit tested anywhere.
/// Views read it with `@Environment(ShopStore.self)`.
@Observable
final class ShopStore {
    static let maxQuantity = 10
    static let maxRecentlyViewed = 12

    private(set) var cart: [CartLine] = [] { didSet { save() } }
    /// Item ids, most recently added first.
    private(set) var wishlist: [String] = [] { didSet { save() } }
    /// Item ids, most recently viewed first.
    private(set) var recentlyViewed: [String] = [] { didSet { save() } }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let storageKey: String
    @ObservationIgnored private var isLoading = false

    init(defaults: UserDefaults = .standard, storageKey: String = "shopState") {
        self.defaults = defaults
        self.storageKey = storageKey
        load()
    }

    // MARK: Cart

    /// Total number of units in the cart (used for the tab badge).
    var cartCount: Int { cart.reduce(0) { $0 + $1.quantity } }

    var cartTotal: Double {
        cart.reduce(0) { total, line in
            total + (fakeItemsByID[line.itemID]?.currentPrice ?? 0) * Double(line.quantity)
        }
    }

    func quantity(of itemID: String) -> Int {
        cart.first { $0.itemID == itemID }?.quantity ?? 0
    }

    /// Adds one unit, up to `maxQuantity`. New items go to the top of the cart.
    func addToCart(_ itemID: String) {
        if let index = cart.firstIndex(where: { $0.itemID == itemID }) {
            cart[index].quantity = min(cart[index].quantity + 1, Self.maxQuantity)
        } else if fakeItemsByID[itemID] != nil {
            cart.insert(CartLine(itemID: itemID, quantity: 1), at: 0)
        }
    }

    /// Sets the quantity, clamped to `maxQuantity`; zero or less removes the line.
    func setQuantity(_ quantity: Int, for itemID: String) {
        guard let index = cart.firstIndex(where: { $0.itemID == itemID }) else { return }
        if quantity <= 0 {
            cart.remove(at: index)
        } else {
            cart[index].quantity = min(quantity, Self.maxQuantity)
        }
    }

    func removeFromCart(_ itemID: String) {
        cart.removeAll { $0.itemID == itemID }
    }

    func clearCart() {
        cart = []
    }

    // MARK: Wishlist

    func isWishlisted(_ itemID: String) -> Bool {
        wishlist.contains(itemID)
    }

    func toggleWishlist(_ itemID: String) {
        if let index = wishlist.firstIndex(of: itemID) {
            wishlist.remove(at: index)
        } else if fakeItemsByID[itemID] != nil {
            wishlist.insert(itemID, at: 0)
        }
    }

    func removeFromWishlist(_ itemID: String) {
        wishlist.removeAll { $0 == itemID }
    }

    /// Moves an item from the wishlist into the cart.
    func moveToCart(_ itemID: String) {
        addToCart(itemID)
        removeFromWishlist(itemID)
    }

    var wishlistItems: [Item] { wishlist.compactMap { fakeItemsByID[$0] } }

    // MARK: Recently viewed

    func markViewed(_ itemID: String) {
        guard fakeItemsByID[itemID] != nil else { return }
        var ids = recentlyViewed.filter { $0 != itemID }
        ids.insert(itemID, at: 0)
        recentlyViewed = Array(ids.prefix(Self.maxRecentlyViewed))
    }

    var recentlyViewedItems: [Item] { recentlyViewed.compactMap { fakeItemsByID[$0] } }

    func clearRecentlyViewed() {
        recentlyViewed = []
    }

    // MARK: Reset

    /// Clears everything, e.g. when the user signs out or deletes their account.
    func reset() {
        isLoading = true
        cart = []
        wishlist = []
        recentlyViewed = []
        isLoading = false
        defaults.removeObject(forKey: storageKey)
    }

    // MARK: Persistence

    private struct Snapshot: Codable {
        var cart: [CartLine]
        var wishlist: [String]
        var recentlyViewed: [String]
    }

    private func load() {
        guard let data = defaults.data(forKey: storageKey),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        isLoading = true
        // Drop anything that no longer exists in the catalogue.
        cart = snapshot.cart.filter { fakeItemsByID[$0.itemID] != nil && $0.quantity > 0 }
        wishlist = snapshot.wishlist.filter { fakeItemsByID[$0] != nil }
        recentlyViewed = snapshot.recentlyViewed.filter { fakeItemsByID[$0] != nil }
        isLoading = false
    }

    private func save() {
        guard !isLoading else { return }
        let snapshot = Snapshot(cart: cart, wishlist: wishlist, recentlyViewed: recentlyViewed)
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: storageKey)
        }
    }
}
