//
//  PricingTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@Suite("Pricing")
struct PricingTests {
    @Test("Flash-sale items carry the discounted price")
    func saleItemsAreDiscounted() throws {
        let item = try #require(Catalog.flashSale.first)
        let sale = try #require(item.salePrice)
        #expect(abs(sale - item.price * (1 - Catalog.flashSaleDiscount)) < 0.01)
        #expect(item.currentPrice == sale)
    }

    @Test("Items not in the flash sale have no sale price")
    func regularItemsAreNotDiscounted() throws {
        let item = try #require(Catalog.all.first { !Catalog.flashSaleIDs.contains($0.id) })
        #expect(item.salePrice == nil)
        #expect(item.currentPrice == item.price)
    }

    @Test("The cart total charges the sale price (finding F)")
    @MainActor
    func cartTotalUsesSalePrice() throws {
        let store = ShopStore(directory: URL.temporaryDirectory.appending(path: UUID().uuidString),
                              legacyDefaults: nil)
        let item = try #require(Catalog.flashSale.first)

        store.addToCart(item.id)

        #expect(abs(store.cartTotal - item.currentPrice) < 0.001)
        #expect(store.cartTotal < item.price)
    }
}
