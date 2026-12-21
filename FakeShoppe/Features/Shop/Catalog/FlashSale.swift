//
//  FlashSale.swift
//  FakeShoppe
//

import SwiftUI

/// The running flash sale: which products, how much off, and until when. Every price
/// in the app (cards, product page, bag, checkout) asks this, so they always agree.
nonisolated struct FlashSale: Hashable, Sendable {
    var productIDs: Set<String>
    var discountPercent: Int
    /// nil until the server has answered.
    var endsAt: Date?
    /// False once the end has passed or the server says there is no sale.
    var isRunning = true

    /// The sale bundled with the app, used before the server answers.
    static let bundled = FlashSale(productIDs: Catalog.flashSaleIDs, discountPercent: Catalog.flashSalePercent)

    /// The sale price, rounded to the cent like the database view `product_prices`
    /// (half a cent rounds up), or nil when the item isn't on sale.
    func salePriceCents(for item: Item) -> Int? {
        guard isRunning, productIDs.contains(item.id) else { return nil }
        return (item.priceCents * (100 - discountPercent) + 50) / 100
    }

    /// What the shopper pays per unit now.
    func currentPriceCents(for item: Item) -> Int {
        salePriceCents(for: item) ?? item.priceCents
    }
}

extension EnvironmentValues {
    /// The flash sale prices come from, set at the app's root from `FlashSaleStore`.
    @Entry var flashSale: FlashSale = .bundled
}
