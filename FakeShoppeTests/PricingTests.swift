//
//  PricingTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Prices")
struct PricingTests {
    private let sale = FlashSale(productIDs: ["item4"], discountPercent: 20)

    @Test("A sale item costs 20% less, rounded to the cent like the server")
    func salePrice() throws {
        let item = try #require(Catalog.item(id: "item4"))
        // Half a cent rounds up, as Postgres does.
        #expect(sale.salePriceCents(for: item) == Int((Double(item.priceCents) * 0.8).rounded()))
        #expect(sale.currentPriceCents(for: item) < item.priceCents)
    }

    @Test("An item outside the sale keeps its price")
    func regularPrice() throws {
        let item = try #require(Catalog.item(id: "item1"))
        #expect(sale.salePriceCents(for: item) == nil)
        #expect(sale.currentPriceCents(for: item) == item.priceCents)
    }

    @Test("The bag total uses the sale price, and the list price once the sale ends")
    func bagTotal() throws {
        let item = try #require(Catalog.item(id: "item4"))
        let store = ShopStore(directory: .temporaryDirectory.appending(path: UUID().uuidString), legacyDefaults: nil)
        store.flashSale = sale
        store.addToCart(item.id)
        #expect(store.subtotalCents == sale.salePriceCents(for: item))
        #expect(store.listTotalCents == item.priceCents)
        store.flashSale.isRunning = false
        #expect(store.subtotalCents == item.priceCents)
    }
}
