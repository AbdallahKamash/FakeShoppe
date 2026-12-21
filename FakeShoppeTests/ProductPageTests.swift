//
//  ProductPageTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Product page")
struct ProductPageTests {
    @Test("Every product's rating matches its reviews")
    func ratingsMatch() {
        for item in Catalog.all {
            let details = Catalog.details(of: item.id)
            let summary = ReviewSummary(Catalog.reviews(of: item.id))
            #expect((3...5).contains(summary.count))
            #expect(details.ratingCount == summary.count)
            #expect(abs(details.rating - summary.average) <= 0.051, "\(item.id)")
        }
    }

    @Test("The distribution counts every star, five first")
    func distribution() {
        let reviews = [5, 5, 3].enumerated().map { ProductReview(id: "\($0)", author: "A", rating: $1, text: "", date: .now) }
        let summary = ReviewSummary(reviews)
        #expect(summary.distribution.map(\.stars) == [5, 4, 3, 2, 1])
        #expect(summary.distribution.map(\.count) == [2, 0, 1, 0, 0])
    }

    @Test("Every product has related ones: same category, never itself")
    func related() {
        for item in Catalog.all {
            let related = Catalog.related(to: item)
            #expect(!related.isEmpty)
            #expect(related.allSatisfy { $0.category == item.category && $0.id != item.id })
        }
    }

    @Test("Without the network the page still has reviews and stock")
    func offline() async {
        let service = BundledCatalogService()
        service.failing = [.reviews, .variants]
        let model = ProductModel(item: Catalog.all[0])
        await model.load(from: service)
        #expect(model.reviews.value?.isEmpty == false)
        #expect(!model.selection.stock.isEmpty)
    }

    @Test("A code opens the product it stands for", arguments: [
        ("fakeshoppe://product/item21", "item21"), ("FS-0021", "item21"), (" fs-0004\n", "item4"),
        ("FS-9999", nil), ("https://example.com", nil), ("5901234123457", nil),
    ] as [(String, String?)])
    func codes(text: String, id: String?) {
        #expect(ProductCode.productID(in: text) == id)
    }

    @Test("A product's printed code reads back as that product")
    func codeRoundTrip() throws {
        for item in Catalog.all {
            #expect(ProductCode.productID(in: try #require(ProductCode.barcode(for: item.id))) == item.id)
        }
    }

    @Test("Delivery skips weekends")
    func deliveryEstimate() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.locale = Locale(identifier: "en_US")
        // Friday 18 December 2026.
        let friday = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 15)))
        let range = DeliveryOption.express.estimate(from: friday, calendar: calendar)
        #expect(calendar.component(.day, from: range.lowerBound) == 21)
        #expect(calendar.component(.day, from: range.upperBound) == 22)
    }

    @Test("Recent searches: newest first, no repeats, refinements replace")
    func recentSearches() {
        let store = ShopStore(directory: .temporaryDirectory.appending(path: UUID().uuidString), legacyDefaults: nil)
        for text in ["watch", "den", "denim", "Watch", "x"] { store.rememberSearch(text) }
        #expect(store.recentSearches == ["Watch", "denim"])
        store.clearRecentSearches()
        #expect(store.recentSearches.isEmpty)
    }

    @Test("A scope narrows a search")
    func scopes() {
        var query = ProductQuery(text: "black")
        query.scope = .clothing
        let results = query.run()
        #expect(!results.isEmpty)
        #expect(results.allSatisfy { ["Shirts", "Pants", "Hoodies"].contains($0.category) })
    }
}
