//
//  OrderService.swift
//  FakeShoppe
//

import Foundation

/// Everything `place_order` is told. Prices are not among it: the server prices the bag.
nonisolated struct OrderRequest: Hashable, Sendable {
    var address: ShippingAddress
    var delivery: DeliveryOption
    var promoCode: String?
    var paymentLabel: String
    /// What the shopper was shown; the server refuses the order if it works out another total.
    var expectedTotalCents: Int
    /// The same for every try of one checkout, so a retry can't place a second order.
    var idempotencyKey: UUID
}

/// Which line of an order, for reviews.
nonisolated struct OrderLineID: Hashable, Sendable {
    let orderID: UUID
    let line: Int
}

/// Orders, promo codes and reviews of what was bought.
/// Live: `SupabaseOrderService`; fake: `InMemoryOrderService`.
protocol OrderService: AnyObject {
    /// - Throws: `OrderFailure`
    func placeOrder(_ request: OrderRequest) async throws -> Order
    /// - Returns: the percentage the code takes off.
    func checkPromoCode(_ code: String) async throws -> PromoCode
    /// The signed-in user's orders with their items, newest first.
    func orders() async throws -> [Order]
    /// When an order reached each status. Empty when the server doesn't keep a history.
    func events(of orderID: UUID) async throws -> [OrderEvent]
    /// Yields whenever one of the user's orders changes, until the caller stops listening.
    func changes() -> AsyncStream<Void>
    func submitReview(_ line: OrderLineID, rating: Int, text: String) async throws
    func reviewedLines() async throws -> Set<OrderLineID>
}

/// Why an order or a code was refused, in words for the shopper.
nonisolated enum OrderFailure: Error, Hashable {
    case notSignedIn, emptyBag, invalidAddress, invalidPromoCode, expiredPromoCode
    case outOfStock(productID: String)
    /// The total the server works out now, when it said.
    case priceChanged(totalCents: Int?)
    case alreadyReviewed
    case tooManyOrders
    case offline
    /// The server doesn't have checkout yet, or something unexpected went wrong.
    case unavailable

    /// Reads the stable codes the database functions raise.
    init(serverMessage message: String) {
        let parts = message.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
        switch parts.first {
        case "not_signed_in": self = .notSignedIn
        case "empty_bag": self = .emptyBag
        case "invalid_address": self = .invalidAddress
        case "invalid_promo_code": self = .invalidPromoCode
        case "expired_promo_code": self = .expiredPromoCode
        case "out_of_stock": self = .outOfStock(productID: parts.count > 1 ? parts[1] : "")
        case "price_changed": self = .priceChanged(totalCents: parts.count > 1 ? Int(parts[1]) : nil)
        case "already_reviewed": self = .alreadyReviewed
        case "too_many_orders": self = .tooManyOrders
        default: self = .unavailable
        }
    }

    var message: String {
        switch self {
        case .notSignedIn: String(localized: "Sign in to place your order.")
        case .emptyBag: String(localized: "Your bag is empty.")
        case .invalidAddress: String(localized: "Check the delivery address: something is missing.")
        case .invalidPromoCode: String(localized: "That code isn't valid. Check the spelling.")
        case .expiredPromoCode: String(localized: "That code has expired.")
        case .outOfStock: String(localized: "Something in your bag just sold out.")
        case .priceChanged: String(localized: "A price changed while you were checking out.")
        case .alreadyReviewed: String(localized: "You've already reviewed this item.")
        case .tooManyOrders: String(localized: "That's a lot of orders in one hour. Please try again later.")
        case .offline: String(localized: "You're offline. Your order wasn't placed; try again when you're connected.")
        case .unavailable: String(localized: "Something went wrong and nothing was ordered. Please try again.")
        }
    }
}
