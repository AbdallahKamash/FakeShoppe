//
//  ShopHomeTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Shop home")
struct ShopHomeTests {
    private let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
    private let catalog = BundledCatalogService()
    private var services: ShopServices { AppEnvironment.inMemory(catalog: catalog).makeServices(cacheDirectory: directory) }

    @Test("Loads the collections and announcements")
    func loads() async {
        let model = ShopHomeModel()
        await model.load(from: services)
        #expect(model.collections.value?.map(\.slug) == ["new-in", "trending", "most-popular", "picked-for-you"])
        #expect(model.announcements.value?.isEmpty == false)
    }

    @Test("One section failing leaves the other, and falls back to the bundled content")
    func partialFailure() async {
        catalog.failing = [.collections]
        let model = ShopHomeModel()
        await model.load(from: services)
        #expect(model.collections.value == Catalog.collections)
        #expect(model.announcements.value == Catalog.announcements)
    }

    @Test("Offline, the last good answer is shown from the file")
    func usesCache() async {
        let saved = [ShopCollection(slug: "winter", title: "Winter", subtitle: "", productIDs: ["item1"])]
        CodableFile<ShopHomeModel.Cache>("shop-home", in: directory).save(.init(collections: saved, announcements: []))
        catalog.failing = [.collections, .announcements]
        let model = ShopHomeModel()
        await model.load(from: services)
        #expect(model.collections.value == saved)
        #expect(model.announcements.value == [])
    }

    @Test("The sale ends at its time even without the network")
    func saleExpires() async {
        let end = Date(timeIntervalSince1970: 1_000)
        let service = InMemoryPromotionService(saleEnd: end)
        let store = FlashSaleStore(service: service)
        await store.refresh(now: Date(timeIntervalSince1970: 900))
        #expect(store.sale.isRunning)
        service.nextError = URLError(.notConnectedToInternet)
        await store.refresh(now: Date(timeIntervalSince1970: 1_001))
        #expect(!store.sale.isRunning)
    }

    @Test("Favourites, saved and viewed categories change the picks")
    func picks() {
        let plain = Catalog.pickedForYou(favorites: [])
        #expect(plain == Catalog.justForYou)
        #expect(Catalog.pickedForYou(favorites: ["Hats"]).first?.category == "Hats")
        // Two saved shoes (4) outrank one favourite (3).
        #expect(Catalog.pickedForYou(favorites: ["Hats"], saved: ["Shoes", "Shoes"]).first?.category == "Shoes")
        #expect(Catalog.pickedForYou(favorites: [], viewed: ["Bags"]).first?.category == "Bags")
    }

    @Test("The countdown splits what's left and never goes below zero")
    func countdown() {
        let now = Date(timeIntervalSince1970: 0)
        let left = FlashSaleCountdown.remaining(until: now.addingTimeInterval(3_725), from: now)
        #expect(left == (1, 2, 5))
        #expect(FlashSaleCountdown.remaining(until: now, from: now.addingTimeInterval(9)) == (0, 0, 0))
    }
}
