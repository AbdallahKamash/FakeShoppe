//
//  Order.swift
//  FakeShoppe
//

import Foundation

/// A row of `orders`, as `place_order` returns it. Money is in cents.
nonisolated struct Order: Codable, Hashable, Identifiable, Sendable {
    enum Status: String, Codable, Sendable, CaseIterable {
        case placed, packed, shipped
        case outForDelivery = "out_for_delivery"
        case delivered, cancelled
    }

    let id: UUID
    let number: String
    let status: Status
    let subtotalCents: Int
    let shippingCents: Int
    let discountCents: Int
    let totalCents: Int
    let promoCode: String?
    /// nil once the account that placed it is deleted.
    let address: ShippingAddress?
    let placedAt: Date
    let statusChangedAt: Date

    enum CodingKeys: String, CodingKey {
        case id, number, status, address
        case subtotalCents = "subtotal_cents", shippingCents = "shipping_cents"
        case discountCents = "discount_cents", totalCents = "total_cents"
        case promoCode = "promo_code", placedAt = "placed_at", statusChangedAt = "status_changed_at"
    }
}
