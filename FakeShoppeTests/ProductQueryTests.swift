//
//  ProductQueryTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Product queries")
struct ProductQueryTests {
    @Test("Filters combine: every result satisfies all of them, on one variant")
    func filtersCombine() {
        var query = ProductQuery(source: .category("Shoes"))
        query.sizes = ["42"]
        query.colors = [.black]
        query.maxPriceCents = 12_000
        query.inStock = true
        let results = query.run()
        #expect(!results.isEmpty)
        for item in results {
            #expect(item.category == "Shoes")
            #expect(FlashSale.bundled.currentPriceCents(for: item) <= 12_000)
            #expect(Catalog.details(of: item.id).variants.contains {
                $0.variant.size == "42" && ColorFamily(colorName: $0.variant.color) == .black && $0.stock > 0
            })
        }
        #expect(query.filterCount == 4)
        query.clearFilters()
        #expect(query.filterCount == 0)
    }

    @Test("Sorting by price goes up and down", arguments: [ProductQuery.Sort.priceLow, .priceHigh])
    func sortsByPrice(sort: ProductQuery.Sort) {
        var query = ProductQuery()
        query.sort = sort
        let prices = query.run().map { FlashSale.bundled.currentPriceCents(for: $0) }
        #expect(prices == (sort == .priceLow ? prices.sorted() : prices.sorted(by: >)))
        #expect(prices.count == Catalog.all.count)
    }

    @Test("A name starting with the text comes before one containing it")
    func ranksNames() {
        let names = ProductQuery(text: "denim").run().map(\.name)
        #expect(names.first?.hasPrefix("Denim") == true)
    }

    @Test("Pages load 24 at a time without repeats")
    func pages() async {
        let service = BundledCatalogService()
        let model = ProductGridModel(query: ProductQuery())
        await model.load(from: service)
        #expect(model.items.count == 24)
        #expect(model.total == Catalog.all.count)
        while model.hasMore { await model.loadMore(from: service) }
        #expect(model.items.count == Catalog.all.count)
        #expect(Set(model.items.map(\.id)).count == Catalog.all.count)
    }

    @Test("A slow answer to an old search never replaces a newer one")
    func dropsStaleAnswers() async {
        let service = BundledCatalogService()
        service.searchDelay = .milliseconds(60)
        let model = ProductGridModel(query: ProductQuery(text: "hat"))
        let first = Task { await model.load(from: service) }
        try? await Task.sleep(for: .milliseconds(15))
        model.query.text = "watch"
        first.cancel()
        await model.load(from: service)
        await first.value
        #expect(model.items == ProductQuery(text: "watch").run())
    }

    @Test("Typing only searches once it pauses")
    func debounces() async {
        let service = BundledCatalogService()
        let model = ProductGridModel(query: ProductQuery())
        for text in ["w", "wa", "wat"] {
            model.query.text = text
            let task = Task { await model.load(from: service, debounce: .milliseconds(50)) }
            try? await Task.sleep(for: .milliseconds(5))
            task.cancel()
            await task.value
        }
        await model.load(from: service, debounce: .milliseconds(10))
        #expect(service.productCalls.map(\.text) == ["wat"])
    }

    @Test("Offline, the bundled catalog answers")
    func offline() async {
        let service = BundledCatalogService()
        service.failing = [.products]
        let model = ProductGridModel(query: ProductQuery(source: .category("Hats")))
        await model.load(from: service)
        #expect(model.isOffline)
        #expect(model.items == Catalog.items(in: "Hats"))
    }

    @Test("A near miss suggests the closest category", arguments: [("shoos", "Shoes"), ("wathces", "Watches"), ("hoody", "Hoodies")])
    func suggests(typed: String, category: String) {
        #expect(SearchSuggestions.closestCategory(to: typed) == category)
    }

    @Test("Something unrelated suggests nothing")
    func suggestsNothing() {
        #expect(SearchSuggestions.closestCategory(to: "refrigerator") == nil)
    }
}
