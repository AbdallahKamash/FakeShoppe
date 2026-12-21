//
//  BagService.swift
//  FakeShoppe
//

import Foundation

/// The signed-in user's bag and wishlist on the server (`bag_items`,
/// `wishlist_items`). Live: `SupabaseBagService`; fake: `InMemoryBagService`.
///
/// A line is a product in one size and colour; lines saved before people could choose
/// have no variant.
protocol BagService: AnyObject {
    /// The bag, most recently changed first.
    func fetchBag(userId: String) async throws -> [CartLine]
    /// Saves a line's quantity; 0 removes the line.
    func setQuantity(_ quantity: Int, of itemID: String, variant: ItemVariant?, userId: String) async throws
    /// The wishlist, most recently added first.
    func fetchWishlist(userId: String) async throws -> [String]
    func setWishlisted(_ isWishlisted: Bool, itemID: String, userId: String) async throws
}

extension BagService {
    func setQuantity(_ quantity: Int, of itemID: String, userId: String) async throws {
        try await setQuantity(quantity, of: itemID, variant: nil, userId: userId)
    }
}
