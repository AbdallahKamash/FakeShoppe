//
//  OrderTotals.swift
//  FakeShoppe
//

import Foundation

/// A promo code the server accepted.
nonisolated struct PromoCode: Codable, Hashable, Sendable {
    let code: String
    let percentOff: Int
}

/// What an order costs, worked out the way `place_order` does it, to the cent. The
/// server's numbers are the ones that count; if they differ, it refuses the order.
nonisolated struct OrderTotals: Hashable, Sendable {
    let subtotalCents: Int
    /// What the flash sale took off, already out of the subtotal.
    let saleSavingsCents: Int
    let discountCents: Int
    let shippingCents: Int

    var totalCents: Int { subtotalCents - discountCents + shippingCents }

    init(subtotalCents: Int, listTotalCents: Int? = nil, promo: PromoCode? = nil, delivery: DeliveryOption = .standard) {
        self.subtotalCents = subtotalCents
        saleSavingsCents = max(0, (listTotalCents ?? subtotalCents) - subtotalCents)
        // Half a cent rounds up, as in Postgres.
        discountCents = (subtotalCents * (promo?.percentOff ?? 0) + 50) / 100
        shippingCents = delivery.costCents(spentCents: subtotalCents - discountCents)
    }

    /// How much more to spend for free standard delivery; nil once it is free.
    var centsToFreeShipping: Int? {
        let missing = DeliveryOption.freeShippingThresholdCents - (subtotalCents - discountCents)
        return missing > 0 ? missing : nil
    }
}
