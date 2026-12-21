//
//  CatalogTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Catalog")
struct CatalogTests {
    @Test func categoriesAreUniqueAndNonEmpty() {
        #expect(!Catalog.categories.isEmpty)
        #expect(Set(Catalog.categories).count == Catalog.categories.count)
    }

    @Test func everyItemBelongsToAListedCategory() {
        let categories = Set(Catalog.categories)
        #expect(Catalog.all.allSatisfy { categories.contains($0.category) })
    }

    @Test func emptyQueryReturnsNothing() {
        #expect(Catalog.search("").isEmpty)
        #expect(Catalog.search("   ").isEmpty)
    }

    @Test func searchIsCaseInsensitiveAndTrimmed() throws {
        let item = try #require(Catalog.all.first)
        let upper = Catalog.search("  \(item.name.uppercased())  ")
        #expect(upper.contains(item))
    }

    @Test func searchMatchesCategory() throws {
        let category = try #require(Catalog.categories.first)
        let results = Catalog.search(category)
        #expect(Catalog.items(in: category).allSatisfy { results.contains($0) })
    }

    @Test func nonsenseQueryFindsNothing() {
        #expect(Catalog.search("zzqxj-no-such-product").isEmpty)
    }

    @Test func shopSectionsAreFilled() {
        #expect(Catalog.newItems.count == 12)
        #expect(Catalog.topProducts.count == 10)
        #expect(Catalog.mostPopular.count == 10)
        #expect(Catalog.justForYou.count == 10)
        #expect(Catalog.flashSale.count == 12)
    }

    @Test func everyItemHasASymbol() {
        #expect(Catalog.all.allSatisfy { !$0.symbolName.isEmpty })
    }

    @Test("The bundled catalog.json decodes, with every collection and sale item pointing at a real product")
    func bundledCatalogIsConsistent() {
        let file = CatalogFile.bundled
        #expect(file.products.count == 95)
        let ids = Set(file.products.map(\.id))
        #expect(ids.count == file.products.count)
        for collection in file.collections {
            #expect(!collection.productIds.isEmpty, "\(collection.slug) is empty")
            #expect(collection.productIds.allSatisfy(ids.contains), "\(collection.slug) names a missing product")
        }
        #expect(file.promotions.flatMap(\.productIds).allSatisfy(ids.contains))
        let categorySlugs = Set(file.categories.map(\.slug))
        #expect(file.products.allSatisfy { categorySlugs.contains($0.category) })
        #expect(file.products.allSatisfy { !$0.variants.isEmpty && !$0.description.isEmpty })
    }

    @Test("Prices come through to the cent")
    func pricesFromCents() throws {
        let tee = try #require(Catalog.item(id: "item1"))
        #expect(tee.price == 19.99)
        #expect(tee.name == "Classic White T-Shirt")
    }

    @Test("Picked for you leads with the chosen categories, taking turns, then the editors' picks")
    func pickedForYou() {
        #expect(Catalog.pickedForYou(favorites: []) == Catalog.justForYou)
        #expect(Catalog.pickedForYou(favorites: ["Not a category"]) == Catalog.justForYou)

        let picked = Catalog.pickedForYou(favorites: ["Shoes", "Bags"], limit: 6)
        #expect(picked.count == 6)
        #expect(picked.map(\.category) == ["Shoes", "Bags", "Shoes", "Bags", "Shoes", "Bags"])
        #expect(Set(picked.map(\.id)).count == picked.count)
        #expect(Catalog.pickedForYou(favorites: ["Shoes"]) != Catalog.pickedForYou(favorites: ["Hats"]))
    }

    @Test("A profile saved before onboarding existed still loads, with no preferences")
    func oldProfileDecodes() throws {
        let json = #"{"id":"u","name":"Ada","email":"a@b.co","firstTime":false,"verified":true}"#
        let profile = try JSONDecoder().decode(Profile.self, from: Data(json.utf8))
        #expect(profile.favoriteCategories.isEmpty)
        #expect(profile.notificationsOptIn == false)
    }

    @Test("Every product photo is a hotlinked Unsplash image with a credit and a description")
    func photosAreCredited() {
        let file = CatalogFile.bundled
        for product in file.products {
            guard let url = product.imageUrl else {
                #expect(product.imageCredit == nil, "\(product.id) has a credit but no photo")
                continue
            }
            #expect(url.host() == "images.unsplash.com", "\(product.id)")
            #expect(product.imageCredit?.sourceUrl.host() == "unsplash.com", "\(product.id)")
            #expect(!(product.imageAlt ?? "").isEmpty, "\(product.id)")
        }
        #expect(file.photoCredits.count == file.products.filter { $0.imageUrl != nil }.count)
    }

    @Test("A product without a photo borrows one from its own category, the same one every time")
    func missingPhotosAreBorrowed() {
        let file = CatalogFile.bundled
        let items = file.items
        let own = Dictionary(uniqueKeysWithValues: file.products.map { ($0.id, $0.imageUrl) })
        let byCategory = Dictionary(grouping: file.products, by: \.category)
        for (product, item) in zip(file.products, items) {
            if let url = own[product.id] ?? nil {
                #expect(item.imageUrl == url, "\(product.id) lost its own photo")
                continue
            }
            let nearest = ["hoodies": "shirts", "accessories": "bags", "pants": "shirts"]
            var pool = (byCategory[product.category] ?? []).compactMap(\.imageUrl)
            if pool.isEmpty, let other = nearest[product.category] {
                pool = (byCategory[other] ?? []).compactMap(\.imageUrl)
            }
            guard !pool.isEmpty else { continue }
            #expect(item.imageUrl.map(pool.contains) == true, "\(product.id) borrowed from another category")
        }
        #expect(items.map(\.imageUrl) == file.items.map(\.imageUrl), "Borrowed photos changed between reads")
        // Only real photos are credited: borrowing adds nothing to the credits.
        #expect(file.photoCredits.count == file.products.filter { $0.imageUrl != nil }.count)
    }

    @Test("Every product shows a photo, its own or a borrowed one")
    func noProductIsWithoutAPhoto() {
        for item in CatalogFile.bundled.items {
            #expect(item.imageUrl != nil, "\(item.id) has no photo")
        }
    }

    @Test("Borrowing spreads photos around rather than giving every product the same one")
    func borrowedPhotosVary() {
        let file = CatalogFile.bundled
        let borrowed = zip(file.products, file.items).filter { $0.0.imageUrl == nil }.compactMap { $0.1.imageUrl }
        #expect(Set(borrowed).count > 1)
    }
}
