//
//  InMemoryBagService.swift
//  FakeShoppe
//

import Foundation

/// A `BagService` kept in memory, for previews, demo launches and tests. One
/// instance stands for the server, so two `ShopStore`s sharing it act like two devices.
final class InMemoryBagService: BagService {
    private(set) var bags: [String: [CartLine]] = [:]
    private(set) var wishlists: [String: [String]] = [:]
    /// Thrown by the next call when set, then cleared.
    var nextError: Error?

    private func failIfNeeded() throws {
        if let error = nextError {
            nextError = nil
            throw error
        }
    }

    func fetchBag(userId: String) async throws -> [CartLine] {
        try failIfNeeded()
        return bags[userId] ?? []
    }

    func setQuantity(_ quantity: Int, of itemID: String, variant: ItemVariant?, userId: String) async throws {
        try failIfNeeded()
        let line = CartLine(itemID: itemID, variant: variant, quantity: quantity)
        var bag = bags[userId] ?? []
        bag.removeAll { $0.id == line.id }
        if quantity > 0 { bag.insert(line, at: 0) }
        bags[userId] = bag
    }

    /// An order took the bag.
    func empty(userId: String) {
        bags[userId] = []
    }

    func fetchWishlist(userId: String) async throws -> [String] {
        try failIfNeeded()
        return wishlists[userId] ?? []
    }

    func setWishlisted(_ isWishlisted: Bool, itemID: String, userId: String) async throws {
        try failIfNeeded()
        var list = (wishlists[userId] ?? []).filter { $0 != itemID }
        if isWishlisted { list.insert(itemID, at: 0) }
        wishlists[userId] = list
    }
}
