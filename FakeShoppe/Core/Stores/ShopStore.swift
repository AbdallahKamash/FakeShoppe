//
//  ShopStore.swift
//  FakeShoppe
//

import Foundation
import Observation
import os

/// Cart, wishlist and recently viewed items, saved in a file on the device.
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

    /// The products ids are checked and looked up against.
    @ObservationIgnored let catalog: CatalogSnapshot
    @ObservationIgnored private let file: CodableFile<Snapshot>
    @ObservationIgnored private var isLoading = false
    /// Who the saved bag and wishlist belong to: nil for a guest's.
    @ObservationIgnored private var ownerID: String?
    /// False for a bag saved before bags synced (no format version in the file):
    /// whoever made it was signed in, but we can't tell who, so it is never merged
    /// into an account.
    @ObservationIgnored private var ownerIsKnown = true
    /// The server copy, once signed in (see `connect`).
    @ObservationIgnored private let bagService: (any BagService)?
    @ObservationIgnored private var connectedUserID: String?
    /// Changes are sent one after another, in the order they were made.
    @ObservationIgnored private var pushes: Task<Void, Never>?

    /// - Parameters:
    ///   - catalog: the products ids refer to; tests pass a small fixture.
    ///   - directory: where the file lives; tests and previews pass a temporary folder.
    ///   - legacyDefaults: where older versions kept this data, moved into the file once;
    ///     nil skips the move.
    init(catalog: CatalogSnapshot = .demo,
         bagService: (any BagService)? = nil,
         directory: URL = CodableFile<Snapshot>.defaultDirectory,
         legacyDefaults: UserDefaults? = .standard) {
        self.catalog = catalog
        self.bagService = bagService
        file = CodableFile("shop", in: directory)
        if let legacyDefaults {
            file.migrate(fromDefaultsKey: "shopState", in: legacyDefaults)
        }
        load()
    }

    // MARK: Cart

    /// Total number of units in the cart (used for the tab badge).
    var cartCount: Int { cart.reduce(0) { $0 + $1.quantity } }

    var cartTotal: Double {
        cart.reduce(0) { total, line in
            total + (catalog.item(id: line.itemID)?.currentPrice ?? 0) * Double(line.quantity)
        }
    }

    func quantity(of itemID: String) -> Int {
        cart.first { $0.itemID == itemID }?.quantity ?? 0
    }

    /// Adds one unit, up to `maxQuantity`. New items go to the top of the cart.
    func addToCart(_ itemID: String) {
        if let index = cart.firstIndex(where: { $0.itemID == itemID }) {
            cart[index].quantity = min(cart[index].quantity + 1, Self.maxQuantity)
        } else if catalog.contains(itemID) {
            cart.insert(CartLine(itemID: itemID, quantity: 1), at: 0)
        }
        pushQuantity(of: itemID)
    }

    /// Sets the quantity, clamped to `maxQuantity`; zero or less removes the line.
    func setQuantity(_ quantity: Int, for itemID: String) {
        guard let index = cart.firstIndex(where: { $0.itemID == itemID }) else { return }
        if quantity <= 0 {
            cart.remove(at: index)
        } else {
            cart[index].quantity = min(quantity, Self.maxQuantity)
        }
        pushQuantity(of: itemID)
    }

    func removeFromCart(_ itemID: String) {
        cart.removeAll { $0.itemID == itemID }
        pushQuantity(of: itemID)
    }

    func clearCart() {
        let removed = cart.map(\.itemID)
        cart = []
        removed.forEach(pushQuantity(of:))
    }

    // MARK: Wishlist

    func isWishlisted(_ itemID: String) -> Bool {
        wishlist.contains(itemID)
    }

    func toggleWishlist(_ itemID: String) {
        if let index = wishlist.firstIndex(of: itemID) {
            wishlist.remove(at: index)
        } else if catalog.contains(itemID) {
            wishlist.insert(itemID, at: 0)
        }
        pushWishlisted(itemID)
    }

    func removeFromWishlist(_ itemID: String) {
        wishlist.removeAll { $0 == itemID }
        pushWishlisted(itemID)
    }

    /// Moves an item from the wishlist into the cart.
    func moveToCart(_ itemID: String) {
        addToCart(itemID)
        removeFromWishlist(itemID)
    }

    var wishlistItems: [Item] { wishlist.compactMap { catalog.item(id: $0) } }

    // MARK: Recently viewed

    func markViewed(_ itemID: String) {
        guard catalog.contains(itemID) else { return }
        var ids = recentlyViewed.filter { $0 != itemID }
        ids.insert(itemID, at: 0)
        recentlyViewed = Array(ids.prefix(Self.maxRecentlyViewed))
    }

    var recentlyViewedItems: [Item] { recentlyViewed.compactMap { catalog.item(id: $0) } }

    func clearRecentlyViewed() {
        recentlyViewed = []
    }

    // MARK: Reset

    /// Clears everything, e.g. when the user signs out or deletes their account.
    /// Forgets the bag, wishlist and history on this device (signing out, or a
    /// different user signing in). The server copy is untouched.
    func reset() {
        connectedUserID = nil
        ownerID = nil
        ownerIsKnown = true
        isLoading = true
        cart = []
        wishlist = []
        recentlyViewed = []
        isLoading = false
        file.remove()
    }

    // MARK: Server copy

    /// Starts keeping the bag and wishlist in step with `userId`'s on the server.
    /// - A guest's bag (from before signing in) is added to the server's.
    /// - A bag already saved for this user is replaced by the server's, which
    ///   is the source of truth.
    /// - A bag left by a different user is dropped, so it never leaks into this account.
    /// If the server can't be reached, the device's copy stays and nothing is sent
    /// until the next `connect`.
    func connect(userId: String) async {
        guard let bagService, connectedUserID != userId else { return }
        let isGuestBag = ownerID == nil && ownerIsKnown
        if ownerID != userId && !isGuestBag {
            reset()
        }
        let guestCart = isGuestBag ? cart : []
        let guestWishlist = isGuestBag ? wishlist : []
        do {
            var remoteCart = try await bagService.fetchBag(userId: userId)
            var remoteWishlist = try await bagService.fetchWishlist(userId: userId)

            for line in guestCart.reversed() {
                let existing = remoteCart.first { $0.itemID == line.itemID }?.quantity ?? 0
                let quantity = min(existing + line.quantity, Self.maxQuantity)
                try await bagService.setQuantity(quantity, of: line.itemID, userId: userId)
                remoteCart.removeAll { $0.itemID == line.itemID }
                remoteCart.insert(CartLine(itemID: line.itemID, quantity: quantity), at: 0)
            }
            for itemID in guestWishlist.reversed() where !remoteWishlist.contains(itemID) {
                try await bagService.setWishlisted(true, itemID: itemID, userId: userId)
                remoteWishlist.insert(itemID, at: 0)
            }

            ownerID = userId
            connectedUserID = userId
            isLoading = true
            cart = remoteCart.filter { catalog.contains($0.itemID) && $0.quantity > 0 }
            wishlist = remoteWishlist.filter { catalog.contains($0) }
            isLoading = false
            save()
        } catch {
            Logger.app.error("Loading the bag from the server failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func pushQuantity(of itemID: String) {
        guard let bagService, let userId = connectedUserID else { return }
        let quantity = quantity(of: itemID)
        enqueue { try await bagService.setQuantity(quantity, of: itemID, userId: userId) }
    }

    private func pushWishlisted(_ itemID: String) {
        guard let bagService, let userId = connectedUserID else { return }
        let isWishlisted = isWishlisted(itemID)
        enqueue { try await bagService.setWishlisted(isWishlisted, itemID: itemID, userId: userId) }
    }

    private func enqueue(_ change: @escaping @MainActor () async throws -> Void) {
        let previous = pushes
        pushes = Task {
            await previous?.value
            do {
                try await change()
            } catch {
                Logger.app.error("Saving the bag to the server failed: \(String(describing: error), privacy: .public)")
            }
        }
    }

    /// Waits for changes already sent (for tests).
    func waitForPushes() async {
        await pushes?.value
    }

    // MARK: Persistence

    nonisolated struct Snapshot: Codable {
        var cart: [CartLine]
        var wishlist: [String]
        var recentlyViewed: [String]
        /// nil for a guest's bag.
        var ownerID: String?
        /// 1 since bags sync with the account; missing in older files, whose owner is unknown.
        var format: Int?
    }

    private func load() {
        guard let snapshot = file.load() else { return }
        isLoading = true
        // Drop anything that no longer exists in the catalogue.
        cart = snapshot.cart.filter { catalog.contains($0.itemID) && $0.quantity > 0 }
        wishlist = snapshot.wishlist.filter { catalog.contains($0) }
        recentlyViewed = snapshot.recentlyViewed.filter { catalog.contains($0) }
        ownerID = snapshot.ownerID
        ownerIsKnown = snapshot.format != nil
        isLoading = false
    }

    private func save() {
        guard !isLoading else { return }
        file.save(Snapshot(cart: cart, wishlist: wishlist, recentlyViewed: recentlyViewed, ownerID: ownerID, format: 1))
    }
}
