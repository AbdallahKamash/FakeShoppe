//
//  BagService.swift
//  FakeShoppe
//

import Foundation

/// The signed-in user's bag and wishlist on the server (`bag_items`,
/// `wishlist_items`). Live: `SupabaseBagService`; fake: `InMemoryBagService`.
///
/// Bag lines here are products without a size or color, as the app adds them
/// today; lines with a variant arrive with the product page redesign.
protocol BagService: AnyObject {
    /// The bag, most recently changed first.
    func fetchBag(userId: String) async throws -> [CartLine]
    /// Saves a line's quantity; 0 removes the line.
    func setQuantity(_ quantity: Int, of itemID: String, userId: String) async throws
    /// The wishlist, most recently added first.
    func fetchWishlist(userId: String) async throws -> [String]
    func setWishlisted(_ isWishlisted: Bool, itemID: String, userId: String) async throws
}
