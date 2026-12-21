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
    /// A store backed by its own throwaway folder.
    private func makeStore() -> (ShopStore, URL) {
        let directory = URL.temporaryDirectory.appending(path: "ShopStoreTests-\(UUID().uuidString)")
        return (ShopStore(directory: directory, legacyDefaults: nil), directory)
    }

    @Test func addingIncreasesQuantityAndTotal() throws {
        let (store, _) = makeStore()
        let item = try #require(fakeItemsByID["item1"])
        store.addToCart(item.id)
        store.addToCart(item.id)
        #expect(store.quantity(of: item.id) == 2)
        #expect(store.cartCount == 2)
        #expect(abs(store.cartTotal - item.price * 2) < 0.001)
    }

    @Test func newItemsGoToTheTop() {
        let (store, _) = makeStore()
        store.addToCart("item1")
        store.addToCart("item2")
        #expect(store.cart.map(\.itemID) == ["item2", "item1"])
    }

    @Test func quantityIsClampedAndZeroRemoves() {
        let (store, _) = makeStore()
        store.addToCart("item1")
        store.setQuantity(99, for: "item1")
        #expect(store.quantity(of: "item1") == ShopStore.maxQuantity)
        store.addToCart("item1")
        #expect(store.quantity(of: "item1") == ShopStore.maxQuantity)
        store.setQuantity(0, for: "item1")
        #expect(store.cart.isEmpty)
    }

    @Test func unknownItemsAreIgnored() {
        let (store, _) = makeStore()
        store.addToCart("item16")      // there is no item16
        store.toggleWishlist("nope")
        store.markViewed("nope")
        #expect(store.cart.isEmpty)
        #expect(store.wishlist.isEmpty)
        #expect(store.recentlyViewed.isEmpty)
    }

    @Test func wishlistTogglesAndMovesToCart() {
        let (store, _) = makeStore()
        store.toggleWishlist("item3")
        #expect(store.isWishlisted("item3"))
        store.moveToCart("item3")
        #expect(!store.isWishlisted("item3"))
        #expect(store.quantity(of: "item3") == 1)
        store.toggleWishlist("item4")
        store.toggleWishlist("item4")
        #expect(store.wishlist.isEmpty)
    }

    @Test func recentlyViewedIsDedupedAndCapped() {
        let (store, _) = makeStore()
        for n in 1...15 { store.markViewed("item\(n)") }
        store.markViewed("item5")
        #expect(store.recentlyViewed.first == "item5")
        #expect(store.recentlyViewed.count == ShopStore.maxRecentlyViewed)
        #expect(Set(store.recentlyViewed).count == store.recentlyViewed.count)
    }

    @Test func stateSurvivesRelaunch() {
        let (store, directory) = makeStore()
        store.addToCart("item1")
        store.toggleWishlist("item2")
        store.markViewed("item3")

        let reopened = ShopStore(directory: directory, legacyDefaults: nil)
        #expect(reopened.quantity(of: "item1") == 1)
        #expect(reopened.isWishlisted("item2"))
        #expect(reopened.recentlyViewed == ["item3"])
    }

    @Test func resetClearsEverythingIncludingStorage() {
        let (store, directory) = makeStore()
        store.addToCart("item1")
        store.toggleWishlist("item2")
        store.reset()
        #expect(store.cart.isEmpty && store.wishlist.isEmpty && store.recentlyViewed.isEmpty)
        #expect(ShopStore(directory: directory, legacyDefaults: nil).cart.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: directory.appending(path: "shop.json").path(percentEncoded: false)))
    }

    @Test func clearingHistoryKeepsCartAndWishlist() {
        let (store, _) = makeStore()
        store.addToCart("item1")
        store.toggleWishlist("item2")
        store.markViewed("item3")
        store.clearRecentlyViewed()
        #expect(store.recentlyViewed.isEmpty)
        #expect(store.quantity(of: "item1") == 1)
        #expect(store.isWishlisted("item2"))
    }
}
