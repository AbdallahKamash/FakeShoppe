//
//  SearchWordsTests.swift
//  FakeShoppeTests
//

import Testing
@testable import FakeShoppe

@Suite("Search words") struct SearchWordsTests {
    @Test("A colour, a kind and a price are told apart")
    func english() {
        let words = SearchWords("Navy hoodies under $60")
        #expect(words.text == "Hoodies")
        #expect(words.colors == [.blue])
        #expect(words.maxPriceCents == 6000)
    }

    @Test("Other ways to say it", arguments: [
        ("trousers less than 45.50 dollars", "Pants", 4550), ("trainers up to 80", "Sneakers", 8000), ("watch <200", "watch", 20000),
    ])
    func prices(search: String, text: String, cents: Int) {
        let words = SearchWords(search)
        #expect(words.text == text)
        #expect(words.maxPriceCents == cents)
    }

    @Test("Sizes need the word size, unless they can't mean anything else")
    func sizes() {
        #expect(SearchWords("size m shirts").sizes == ["M"])
        #expect(SearchWords("xl hoodie").sizes == ["XL"])
        #expect(SearchWords("shoes size 42").sizes == ["42"])
        #expect(SearchWords("m").sizes.isEmpty)
        #expect(SearchWords("size").text == "size")
    }

    @Test("Sale and stock")
    func saleAndStock() {
        #expect(SearchWords("bags on sale").onSale)
        #expect(SearchWords("bags on sale").text == "Bags")
        #expect(SearchWords("hats in stock").inStock)
        #expect(SearchWords("hats in stock").text == "Hats")
    }

    @Test("Arabic, with its digits, forms and article", arguments: [
        ("قمصان", "Shirts", ColorFamily?.none, Int?.none),
        ("هودي أسود", "Hoodies", .black, nil),
        ("الحقائب السوداء", "Bags", .black, nil),
        ("حذاء أبيض أقل من ٦٠", "Shoes", .white, 6000),
    ])
    func arabic(search: String, text: String, color: ColorFamily?, cents: Int?) {
        let words = SearchWords(search)
        #expect(words.text == text)
        #expect(words.colors == Set([color].compactMap(\.self)))
        #expect(words.maxPriceCents == cents)
    }

    @Test("A product's own name is never taken apart", arguments: ["Black Oversized Tee", "Leather", "men", "Zip Hoodie Navy", "sneakers"])
    func names(search: String) {
        #expect(ProductQuery(text: search).understood == nil)
        #expect(ProductQuery(text: search).resolved == ProductQuery(text: search))
    }

    @Test("What was understood joins the shopper's own filters, and the results obey all of it")
    func resolved() {
        let query = ProductQuery(text: "black shirts under 100", maxPriceCents: 5000)
        #expect(query.resolved.maxPriceCents == 5000)
        #expect(query.resolved.colors == [.black])
        let items = query.resolved.run()
        #expect(!items.isEmpty)
        for item in items {
            #expect(FlashSale.bundled.currentPriceCents(for: item) <= 5000)
            #expect(Catalog.details(of: item.id).variants.contains { ColorFamily(colorName: $0.variant.color) == .black })
        }
        #expect(ProductQuery(text: "قمصان").resolved.run().contains { $0.category == "Shirts" })
    }

    @Test("Asked to, a search is taken letter by letter")
    func literally() {
        var query = ProductQuery(text: "navy hoodie")
        #expect(query.understood != nil)
        query.takesWordsLiterally = true
        #expect(query.understood == nil)
    }

    @Test("Words in another order still find the product")
    func otherOrder() {
        let name = "Black Oversized Tee"
        #expect(ProductQuery(text: "oversized tee black").resolved.run().contains { $0.name == name })
        #expect(ProductQuery(text: "tee oversized").resolved.run().contains { $0.name == name })
    }

    @Test("A small bag is not a size, a size small is")
    func smallThings() {
        #expect(SearchWords("small bag").sizes.isEmpty)
        #expect(SearchWords("size small shirt").sizes == ["S"])
        #expect(SearchWords("short sleeve shirts").text == "short sleeve Shirts")
    }

    private func found(_ search: String) -> [Item] { ProductQuery(text: search).resolved.run() }

    @Test("Prices as people write them", arguments: [
        ("watches under 1,000", "Watches", 100_000), ("bags under 45,50", "Bags", 4550), ("bags under ٥٠٫٥", "Bags", 5050),
        ("هودي أقل من ٦٠ دولارًا", "Hoodies", 6000), ("shoes under $80", "Shoes", 8000),
    ])
    func writtenPrices(search: String, text: String, cents: Int) {
        #expect(SearchWords(search).text == text)
        #expect(SearchWords(search).maxPriceCents == cents)
        #expect(!found(search).isEmpty)
    }

    @Test("Every way to write T-shirt finds the tees", arguments: ["t-shirt", "t-shirts", "t shirt", "tee shirts", "tshirt", "tees", "تيشيرت", "تي شيرت"])
    func tees(search: String) {
        let names = Set(found(search).map(\.name))
        #expect(names.isSuperset(of: ["Classic White T-Shirt", "Black Oversized Tee", "Sleeveless Tee"]))
        #expect(!names.contains("Steel Watch"))
        #expect(found("black \(search)").contains { $0.name == "Black Oversized Tee" })
    }

    @Test("Who it is for doesn't get in the way", arguments: [
        ("watch for men", "Watches"), ("women\u{2019}s bag", "Bags"), ("حذاء رجالي", "Shoes"), ("ساعة يد", "Watches"),
    ])
    func forWhom(search: String, category: String) {
        #expect(found(search).contains { $0.category == category })
    }

    @Test("Hats are hats, not everything that says \u{201C}that\u{201D}", arguments: ["hats", "hat", "قبعات"])
    func onlyHats(search: String) {
        #expect(!found(search).isEmpty)
        #expect(found(search).allSatisfy { $0.category == "Hats" })
    }

    @Test("A letter size also finds the hats and gloves made for two sizes")
    func doubleSizes() {
        #expect(found("xl cap").contains { $0.category == "Hats" })
        #expect(found("hats size l").allSatisfy { $0.category == "Hats" })
        #expect(!found("hats size l").isEmpty)
    }

    @Test("A colour alone is a colour", arguments: [("navy", ColorFamily.blue), ("tan", .brown), ("grey", .grey), ("black", .black)])
    func colorAlone(search: String, color: ColorFamily) {
        #expect(ProductQuery(text: search).understood?.colors == [color])
        #expect(found(search).allSatisfy { item in Catalog.details(of: item.id).variants.contains { ColorFamily(colorName: $0.variant.color) == color } })
    }

    @Test("When the server finds nothing, the phone answers with today's sale, and never about stock")
    @MainActor
    func fallback() async {
        let service = EmptyCatalogService()
        let model = ProductGridModel(query: ProductQuery(text: "strap leather"))
        await model.load(from: service)
        #expect(!model.items.isEmpty)
        model.sale = FlashSale(productIDs: [], discountPercent: 0, isRunning: false)
        model.query = ProductQuery(text: "strap leather", onSale: true)
        await model.load(from: service)
        #expect(model.items.isEmpty)
        model.query = ProductQuery(text: "strap leather", inStock: true)
        await model.load(from: service)
        #expect(model.items.isEmpty)
    }

    @Test("The grid runs what was understood")
    @MainActor
    func grid() async {
        let service = BundledCatalogService()
        let model = ProductGridModel(query: ProductQuery(text: "black shirts under 100"))
        await model.load(from: service)
        #expect(!model.items.isEmpty)
        #expect(service.productCalls.first?.colors == [.black])
    }
}

/// A server that answers, but finds nothing.
@MainActor
private final class EmptyCatalogService: CatalogService {
    func collections() async throws -> [ShopCollection] { [] }
    func announcements() async throws -> [Announcement] { [] }
    func variants(of productID: String) async throws -> [VariantStock] { [] }
    func reviews(of productID: String) async throws -> [ProductReview] { [] }
    func products(_ query: ProductQuery, offset: Int, limit: Int) async throws -> ProductPage { ProductPage(items: [], total: 0) }
}
