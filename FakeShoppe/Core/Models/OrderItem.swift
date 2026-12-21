//
//  OrderItem.swift
//  FakeShoppe
//

import Foundation

/// A line of an order (`order_items`): the name and price as they were when ordered.
nonisolated struct OrderItem: Codable, Hashable, Sendable {
    let orderId: UUID
    let line: Int
    /// nil if the product has since left the catalogue.
    let productId: String?
    let name: String
    let size: String?
    let color: String?
    let priceCents: Int
    let quantity: Int

    enum CodingKeys: String, CodingKey {
        case line, size, color, quantity
        case orderId = "order_id", productId = "product_id"
        case name = "name_snapshot", priceCents = "price_cents"
    }
}
