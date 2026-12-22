//
//  ShopStoreTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Shop store")
struct ShopStoreTests {
    /// A small catalog of its own, so these tests don't depend on the demo data:
    /// five named items, plus ten socks to fill the recently viewed list past its cap.
    private let catalog = CatalogSnapshot(items: [
        Item(id: "tee", name: "Plain Tee", price: 12.5, imageUrl: nil, category: "Shirts"),
        Item(id: "jeans", name: "Straight Jeans", price: 49, imageUrl: nil, category: "Pants"),
        Item(id: "cap", name: "Canvas Cap", price: 18, imageUrl: nil, category: "Hats"),
        Item(id: "scarf", name: "Wool Scarf", price: 25, imageUrl: nil, category: "Accessories"),
        Item(id: "boots", name: "Chelsea Boots", price: 95, imageUrl: nil, category: "Shoes"),
    ] + (1...10).map { Item(id: "sock\($0)", name: "Sock \($0)", price: 5, imageUrl: nil, category: "Socks") })

    /// A store backed by the fixture catalog and its own throwaway folder.
    private func makeStore() -> (ShopStore, URL) {
        let directory = URL.temporaryDirectory.appending(path: "ShopStoreTests-\(UUID().uuidString)")
        return (ShopStore(catalog: catalog, directory: directory, legacyDefaults: nil), directory)
    }

    @Test func addingIncreasesQuantityAndTotal() throws {
        let (store, _) = makeStore()
        let item = try #require(catalog.item(id: "tee"))
        store.addToCart(item.id)
        store.addToCart(item.id)
        #expect(store.quantity(of: item.id) == 2)
        #expect(store.cartCount == 2)
        #expect(store.subtotalCents == item.priceCents * 2)
    }

    @Test("A saved item says how much cheaper it got, also after a relaunch, and not when it got dearer")
    func priceDrops() throws {
        let (store, directory) = makeStore()
        let jeans = try #require(catalog.item(id: "jeans"))
        store.flashSale = FlashSale(productIDs: [], discountPercent: 0)
        store.toggleWishlist("jeans")
        #expect(store.priceDropCents(for: jeans) == nil)

        let reopened = ShopStore(catalog: catalog, directory: directory, legacyDefaults: nil)
        reopened.flashSale = FlashSale(productIDs: ["jeans"], discountPercent: 20)
        #expect(reopened.priceDropCents(for: jeans) == 980)

        // Saved again during the sale: the sale price is now the one to beat.
        reopened.toggleWishlist("jeans")
        #expect(reopened.priceDropCents(for: jeans) == nil)
        reopened.toggleWishlist("jeans")
        reopened.flashSale = FlashSale(productIDs: [], discountPercent: 0)
        #expect(reopened.priceDropCents(for: jeans) == nil)
        reopened.reset()
        #expect(reopened.savedPrices.isEmpty)
    }

    @Test func newItemsGoToTheTop() {
        let (store, _) = makeStore()
        store.addToCart("tee")
        store.addToCart("jeans")
        #expect(store.cart.map(\.itemID) == ["jeans", "tee"])
    }

    @Test func quantityIsClampedAndZeroRemoves() {
        let (store, _) = makeStore()
        store.addToCart("tee")
        store.setQuantity(99, for: "tee")
        #expect(store.quantity(of: "tee") == ShopStore.maxQuantity)
        store.addToCart("tee")
        #expect(store.quantity(of: "tee") == ShopStore.maxQuantity)
        store.setQuantity(0, for: "tee")
        #expect(store.cart.isEmpty)
    }

    @Test func unknownItemsAreIgnored() {
        let (store, _) = makeStore()
        store.addToCart("hoodie")      // not in the catalog
        store.toggleWishlist("nope")
        store.markViewed("nope")
        #expect(store.cart.isEmpty)
        #expect(store.wishlist.isEmpty)
        #expect(store.recentlyViewed.isEmpty)
    }

    @Test func wishlistTogglesAndMovesToCart() {
        let (store, _) = makeStore()
        store.toggleWishlist("cap")
        #expect(store.isWishlisted("cap"))
        store.moveToCart("cap")
        #expect(!store.isWishlisted("cap"))
        #expect(store.quantity(of: "cap") == 1)
        store.toggleWishlist("scarf")
        store.toggleWishlist("scarf")
        #expect(store.wishlist.isEmpty)
    }

    @Test func recentlyViewedIsDedupedAndCapped() {
        let (store, _) = makeStore()
        for item in catalog.items { store.markViewed(item.id) }   // 15 items, cap is 12
        store.markViewed("boots")
        #expect(store.recentlyViewed.first == "boots")
        #expect(store.recentlyViewed.count == ShopStore.maxRecentlyViewed)
        #expect(Set(store.recentlyViewed).count == store.recentlyViewed.count)
    }

    @Test func stateSurvivesRelaunch() {
        let (store, directory) = makeStore()
        store.addToCart("tee")
        store.toggleWishlist("jeans")
        store.markViewed("cap")

        let reopened = ShopStore(catalog: catalog, directory: directory, legacyDefaults: nil)
        #expect(reopened.quantity(of: "tee") == 1)
        #expect(reopened.isWishlisted("jeans"))
        #expect(reopened.recentlyViewed == ["cap"])
    }

    @Test func resetClearsEverythingIncludingStorage() {
        let (store, directory) = makeStore()
        store.addToCart("tee")
        store.toggleWishlist("jeans")
        store.reset()
        #expect(store.cart.isEmpty && store.wishlist.isEmpty && store.recentlyViewed.isEmpty)
        #expect(ShopStore(catalog: catalog, directory: directory, legacyDefaults: nil).cart.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: directory.appending(path: "shop.json").path(percentEncoded: false)))
    }

    @Test func clearingHistoryKeepsCartAndWishlist() {
        let (store, _) = makeStore()
        store.addToCart("tee")
        store.toggleWishlist("jeans")
        store.markViewed("cap")
        store.clearRecentlyViewed()
        #expect(store.recentlyViewed.isEmpty)
        #expect(store.quantity(of: "tee") == 1)
        #expect(store.isWishlisted("jeans"))
    }
}
