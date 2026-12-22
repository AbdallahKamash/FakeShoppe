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
    /// Missing on orders read from a server without the checkout update.
    var delivery: DeliveryOption?
    var paymentLabel: String?
    /// The products, when they were fetched with the order.
    var items: [OrderItem]?

    enum CodingKeys: String, CodingKey {
        case id, number, status, address
        case subtotalCents = "subtotal_cents", shippingCents = "shipping_cents"
        case discountCents = "discount_cents", totalCents = "total_cents"
        case promoCode = "promo_code", placedAt = "placed_at", statusChangedAt = "status_changed_at"
        case delivery, paymentLabel = "payment_label", items = "order_items"
    }
}

nonisolated extension Order.Status: Identifiable {
    var id: Self { self }

    /// The steps an order goes through, in order.
    static let journey: [Order.Status] = [.placed, .packed, .shipped, .outForDelivery, .delivered]

    var title: String {
        switch self {
        case .placed: String(localized: "Placed")
        case .packed: String(localized: "Packed")
        case .shipped: String(localized: "Shipped")
        case .outForDelivery: String(localized: "Out for Delivery")
        case .delivered: String(localized: "Delivered")
        case .cancelled: String(localized: "Cancelled")
        }
    }

    var symbolName: String {
        switch self {
        case .placed: "checkmark"
        case .packed: "shippingbox"
        case .shipped: "airplane"
        case .outForDelivery: "truck.box"
        case .delivered: "house"
        case .cancelled: "xmark"
        }
    }

    var isActive: Bool { self != .delivered && self != .cancelled }
}

/// When an order reached a status (`order_events`).
nonisolated struct OrderEvent: Codable, Hashable, Sendable {
    let status: Order.Status
    let happenedAt: Date

    enum CodingKeys: String, CodingKey { case status, happenedAt = "happened_at" }
}
