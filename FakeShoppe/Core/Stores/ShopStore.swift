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
    private(set) var wishlist: [String] = [] {
        didSet {
            rememberPrices()
            save()
        }
    }
    /// What each wishlist item cost when this phone first saw it saved, for `priceDropCents`.
    private(set) var savedPrices: [String: Int] = [:]
    /// Item ids, most recently viewed first.
    private(set) var recentlyViewed: [String] = [] { didSet { save() } }

    /// What was searched for, newest first.
    private(set) var recentSearches: [String] = [] { didSet { save() } }

    /// What the bag's prices come from; the app's root keeps it in step with `FlashSaleStore`.
    var flashSale: FlashSale = .bundled

    /// The code the shopper entered, for this visit.
    var promo: PromoCode?

    /// Told how far this visit got (see `EventLog`).
    @ObservationIgnored var onEvent: (ShopEvent) -> Void = { _ in }

    /// Sent with every try to order this bag, so a retry after a lost answer (even from a
    /// reopened checkout) returns the first order instead of placing a second one.
    @ObservationIgnored private(set) var checkoutKey = UUID()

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
    /// Changes the server hasn't had yet, saved with the bag so they survive a relaunch.
    @ObservationIgnored private var outbox: [PendingChange] = []
    /// Changes on sign-out, so an answer for the previous account is ignored.
    @ObservationIgnored private var session = 0
    /// The task sending the outbox, while there is one.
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

    /// The bag's total at list prices, before any sale.
    var listTotalCents: Int {
        cart.reduce(0) { $0 + (catalog.item(id: $1.itemID)?.priceCents ?? 0) * $1.quantity }
    }

    /// What the bag costs now, sale prices included, before promo codes and shipping.
    var subtotalCents: Int {
        cart.reduce(0) { total, line in
            total + (catalog.item(id: line.itemID).map(flashSale.currentPriceCents(for:)) ?? 0) * line.quantity
        }
    }

    /// The bag's cost with the promo code and `delivery`.
    func totals(delivery: DeliveryOption = .standard) -> OrderTotals {
        OrderTotals(subtotalCents: subtotalCents, listTotalCents: listTotalCents, promo: promo, delivery: delivery)
    }

    /// Units of a product in the bag, in every size and colour.
    func quantity(of itemID: String) -> Int {
        cart.reduce(0) { $0 + ($1.itemID == itemID ? $1.quantity : 0) }
    }

    /// Units of one size and colour.
    func quantity(of itemID: String, variant: ItemVariant?) -> Int {
        cart.first { $0.itemID == itemID && $0.variant == variant }?.quantity ?? 0
    }

    /// Adds one unit, up to `maxQuantity`. New lines go to the top of the bag.
    func addToCart(_ itemID: String, variant: ItemVariant? = nil) {
        let id = CartLine.id(itemID: itemID, variant: variant)
        if let index = cart.firstIndex(where: { $0.id == id }) {
            cart[index].quantity = min(cart[index].quantity + 1, Self.maxQuantity)
        } else if catalog.contains(itemID) {
            cart.insert(CartLine(itemID: itemID, variant: variant, quantity: 1), at: 0)
        }
        onEvent(.addToBag)
        pushQuantity(of: itemID, variant: variant)
    }

    /// Puts an earlier order's items in the bag again, in the same sizes and amounts.
    /// - Returns: how many units were still sold and fitted.
    func addAgain(_ items: [OrderItem]) -> Int {
        let before = cartCount
        for item in items {
            guard let id = item.productId else { continue }
            for _ in 0..<item.quantity { addToCart(id, variant: item.variant) }
        }
        return cartCount - before
    }

    /// Sets a line's quantity, clamped to `maxQuantity`; zero or less removes the line.
    func setQuantity(_ quantity: Int, for lineID: CartLine.ID) {
        guard let index = cart.firstIndex(where: { $0.id == lineID }) else { return }
        let line = cart[index]
        if quantity <= 0 {
            cart.remove(at: index)
        } else {
            cart[index].quantity = min(quantity, Self.maxQuantity)
        }
        pushQuantity(of: line.itemID, variant: line.variant)
    }

    func removeFromCart(_ lineID: CartLine.ID) {
        setQuantity(0, for: lineID)
    }

    /// Puts a removed line back where it was, for Undo.
    func restore(_ line: CartLine, at index: Int) {
        guard !cart.contains(where: { $0.id == line.id }) else { return }
        cart.insert(line, at: min(max(index, 0), cart.count))
        pushQuantity(of: line.itemID, variant: line.variant)
    }

    func clearCart() {
        let removed = cart
        cart = []
        removed.forEach { pushQuantity(of: $0.itemID, variant: $0.variant) }
    }

    /// The order took the bag on the server; empties the device's copy without sending anything,
    /// then shows whatever the server's bag still holds.
    func bagWasOrdered() async {
        onEvent(.placeOrder)
        promo = nil
        checkoutKey = UUID()
        cart = []
        if let connectedUserID { await rollBack(userId: connectedUserID, session: session) }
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

    /// Moves a bag line to the wishlist.
    func saveForLater(_ lineID: CartLine.ID) {
        guard let line = cart.first(where: { $0.id == lineID }) else { return }
        if !isWishlisted(line.itemID) { toggleWishlist(line.itemID) }
        removeFromCart(lineID)
    }

    /// Moves an item from the wishlist into the cart.
    func moveToCart(_ itemID: String, variant: ItemVariant? = nil) {
        addToCart(itemID, variant: variant)
        removeFromWishlist(itemID)
    }

    /// How much less a wishlist item costs now than when it was saved; nil when it doesn't.
    func priceDropCents(for item: Item) -> Int? {
        guard let saved = savedPrices[item.id] else { return nil }
        let drop = saved - flashSale.currentPriceCents(for: item)
        return drop > 0 ? drop : nil
    }

    private func rememberPrices() {
        var prices: [String: Int] = [:]
        for id in wishlist {
            prices[id] = savedPrices[id] ?? catalog.item(id: id).map(flashSale.currentPriceCents(for:))
        }
        savedPrices = prices
    }

    var wishlistItems: [Item] { wishlist.compactMap { catalog.item(id: $0) } }

    // MARK: Recently viewed

    func markViewed(_ itemID: String) {
        guard catalog.contains(itemID) else { return }
        onEvent(.viewProduct)
        var ids = recentlyViewed.filter { $0 != itemID }
        ids.insert(itemID, at: 0)
        recentlyViewed = Array(ids.prefix(Self.maxRecentlyViewed))
    }

    var recentlyViewedItems: [Item] { recentlyViewed.compactMap { catalog.item(id: $0) } }

    func clearRecentlyViewed() {
        recentlyViewed = []
    }

    // MARK: Reset

    /// However a session ended (signing out, elsewhere, or the account deleted), the next
    /// person to use this phone must not see the last one's bag. A guest's own bag stays.
    func sessionEnded() {
        if ownerID != nil { reset() }
    }

    /// Clears everything, e.g. when the user signs out or deletes their account.
    /// Forgets the bag, wishlist and history on this device (signing out, or a
    /// different user signing in). The server copy is untouched.
    func reset() {
        connectedUserID = nil
        ownerID = nil
        ownerIsKnown = true
        session += 1
        outbox = []
        promo = nil
        checkoutKey = UUID()
        isLoading = true
        recentSearches = []
        cart = []
        wishlist = []
        recentlyViewed = []
        isLoading = false
        file.remove()
    }

    // MARK: Searches

    /// Remembers a search. Refining the last one ("den" → "denim") replaces it.
    func rememberSearch(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count > 1 else { return }
        var searches = recentSearches.filter { $0.localizedCaseInsensitiveCompare(text) != .orderedSame }
        if let last = searches.first, text.lowercased().hasPrefix(last.lowercased()) { searches.removeFirst() }
        recentSearches = Array(([text] + searches).prefix(8))
    }

    func clearRecentSearches() {
        recentSearches = []
    }

    // MARK: Server copy

    /// A change the server hasn't confirmed yet: the state one line or one saved item
    /// should end up in. A newer change to the same thing replaces it, so sending one
    /// twice does no harm.
    nonisolated enum PendingChange: Codable, Hashable, Sendable {
        /// Quantity 0 removes the line.
        case line(CartLine)
        case saved(itemID: String, isSaved: Bool)

        var key: String {
            switch self {
            case .line(let line): "line|\(line.id)"
            case .saved(let itemID, _): "saved|\(itemID)"
            }
        }
    }

    /// Starts keeping the bag and wishlist in step with `userId`'s on the server.
    /// - A guest's bag (from before signing in) is added to the server's.
    /// - A bag already saved for this user is replaced by the server's, with the changes
    ///   the server hasn't had yet (made offline) put on top.
    /// - A bag left by a different user is dropped, so it never leaks into this account.
    /// If the server can't be reached, the device's copy stays, and `sync` tries again.
    func connect(userId: String) async {
        guard let bagService, connectedUserID != userId else { return }
        if ownerID != userId && !(ownerID == nil && ownerIsKnown) {
            reset()
        }
        let session = session
        do {
            var remoteCart = try await bagService.fetchBag(userId: userId)
            var remoteWishlist = try await bagService.fetchWishlist(userId: userId)
            // Signed out, or connected by another caller, while waiting.
            guard session == self.session, connectedUserID != userId else { return }

            if ownerID == nil {
                // The merge happens here in one step and is saved with its outbox, so a
                // connection lost halfway can't add the guest's bag twice.
                for line in cart.reversed() {
                    let existing = remoteCart.first { $0.id == line.id }?.quantity ?? 0
                    var merged = line
                    merged.quantity = min(existing + line.quantity, Self.maxQuantity)
                    queue(.line(merged))
                }
                for itemID in wishlist.reversed() where !remoteWishlist.contains(itemID) {
                    queue(.saved(itemID: itemID, isSaved: true))
                }
            }
            for change in outbox {
                switch change {
                case .line(let line):
                    let index = remoteCart.firstIndex { $0.id == line.id }
                    if let index { remoteCart.remove(at: index) }
                    if line.quantity > 0 { remoteCart.insert(line, at: index ?? 0) }
                case .saved(let itemID, let isSaved):
                    let index = remoteWishlist.firstIndex(of: itemID)
                    if let index { remoteWishlist.remove(at: index) }
                    if isSaved { remoteWishlist.insert(itemID, at: index ?? 0) }
                }
            }

            isLoading = true
            ownerID = userId
            connectedUserID = userId
            cart = remoteCart.filter { catalog.contains($0.itemID) && $0.quantity > 0 }
            wishlist = remoteWishlist.filter { catalog.contains($0) }
            isLoading = false
            save()
            flush()
            await waitForPushes()
        } catch {
            Logger.app.error("Loading the bag from the server failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// Call when the network comes back or the app returns to the front: connects if
    /// that failed before, otherwise sends what is waiting.
    func sync(userId: String) async {
        if connectedUserID == userId {
            flush()
            await waitForPushes()
        } else {
            await connect(userId: userId)
        }
    }

    /// True when the server has every change, which an order needs.
    var isSynced: Bool { outbox.isEmpty }

    private func pushQuantity(of itemID: String, variant: ItemVariant?) {
        push(.line(CartLine(itemID: itemID, variant: variant, quantity: quantity(of: itemID, variant: variant))))
    }

    private func pushWishlisted(_ itemID: String) {
        push(.saved(itemID: itemID, isSaved: isWishlisted(itemID)))
    }

    private func push(_ change: PendingChange) {
        // A guest's bag has no server copy; signing in sends all of it.
        guard bagService != nil, ownerID != nil else { return }
        queue(change)
        save()
        flush()
    }

    private func queue(_ change: PendingChange) {
        outbox.removeAll { $0.key == change.key }
        outbox.append(change)
    }

    /// Sends the outbox, one change after another. Does nothing while already sending.
    private func flush() {
        guard connectedUserID != nil, pushes == nil, !outbox.isEmpty else { return }
        pushes = Task { await sendOutbox() }
    }

    private func sendOutbox() async {
        defer { pushes = nil }
        guard let bagService, let userId = connectedUserID else { return }
        let session = session
        var wasRefused = false
        while session == self.session, let change = outbox.first {
            do {
                switch change {
                case .line(let line):
                    try await bagService.setQuantity(line.quantity, of: line.itemID, variant: line.variant, userId: userId)
                case .saved(let itemID, let isSaved):
                    try await bagService.setWishlisted(isSaved, itemID: itemID, userId: userId)
                }
            } catch where error is URLError || error is CancellationError {
                // No connection: everything stays queued for `sync`.
                Logger.app.error("Offline; \(self.outbox.count) bag changes wait to be sent")
                return
            } catch {
                Logger.app.error("The server refused a bag change: \(String(describing: error), privacy: .public)")
                wasRefused = true
            }
            guard session == self.session else { return }
            // Gone unless it was changed again meanwhile.
            outbox.removeAll { $0 == change }
            save()
        }
        if wasRefused { await rollBack(userId: userId, session: session) }
    }

    /// A refused change was shown but never saved, so show the server's truth again.
    private func rollBack(userId: String, session: Int) async {
        guard let bagService,
              let bag = try? await bagService.fetchBag(userId: userId),
              let saved = try? await bagService.fetchWishlist(userId: userId),
              session == self.session, outbox.isEmpty else { return }
        cart = bag.filter { catalog.contains($0.itemID) && $0.quantity > 0 }
        wishlist = saved.filter { catalog.contains($0) }
    }

    /// Waits for the changes being sent (for tests, and before placing an order).
    func waitForPushes() async {
        while let pushes { await pushes.value }
    }

    // MARK: Persistence

    nonisolated struct Snapshot: Codable {
        var cart: [CartLine]
        var wishlist: [String]
        var recentlyViewed: [String]
        /// nil for a guest's bag.
        var ownerID: String?
        /// Missing in files from before these existed.
        var recentSearches: [String]?
        var savedPrices: [String: Int]?
        var outbox: [PendingChange]?
        /// 1 since bags sync with the account; missing in older files, whose owner is unknown.
        var format: Int?
    }

    private func load() {
        guard let snapshot = file.load() else { return }
        isLoading = true
        // Drop anything that no longer exists in the catalogue.
        cart = snapshot.cart.filter { catalog.contains($0.itemID) && $0.quantity > 0 }
        savedPrices = snapshot.savedPrices ?? [:]
        wishlist = snapshot.wishlist.filter { catalog.contains($0) }
        recentlyViewed = snapshot.recentlyViewed.filter { catalog.contains($0) }
        recentSearches = snapshot.recentSearches ?? []
        outbox = snapshot.outbox ?? []
        ownerID = snapshot.ownerID
        ownerIsKnown = snapshot.format != nil
        isLoading = false
    }

    private func save() {
        guard !isLoading else { return }
        file.save(Snapshot(cart: cart, wishlist: wishlist, recentlyViewed: recentlyViewed, ownerID: ownerID,
                           recentSearches: recentSearches, savedPrices: savedPrices, outbox: outbox, format: 1))
    }
}
