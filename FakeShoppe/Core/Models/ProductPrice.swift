//
//  ProductPrice.swift
//  FakeShoppe
//

import Foundation

/// A row of the `product_prices` view: the list price and, during a promotion,
/// the sale price and when the sale ends.
nonisolated struct ProductPrice: Codable, Hashable, Sendable {
    let productId: String
    let priceCents: Int
    let salePriceCents: Int?
    let saleEndsAt: Date?

    /// What the shopper pays now.
    var currentCents: Int { salePriceCents ?? priceCents }

    enum CodingKeys: String, CodingKey {
        case productId = "product_id", priceCents = "price_cents"
        case salePriceCents = "sale_price_cents", saleEndsAt = "sale_ends_at"
    }
}
