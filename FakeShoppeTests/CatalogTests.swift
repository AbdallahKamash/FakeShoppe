//
//  CatalogTests.swift
//  FakeShoppeTests
//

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
        #expect(fakeItems.allSatisfy { categories.contains($0.category) })
    }

    @Test func emptyQueryReturnsNothing() {
        #expect(Catalog.search("").isEmpty)
        #expect(Catalog.search("   ").isEmpty)
    }

    @Test func searchIsCaseInsensitiveAndTrimmed() throws {
        let item = try #require(fakeItems.first)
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
        #expect(fakeItems.allSatisfy { !$0.symbolName.isEmpty })
    }
}
