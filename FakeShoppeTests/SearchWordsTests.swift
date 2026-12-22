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
        #expect(words.text == "Hoodie")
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
        #expect(SearchWords("bags on sale").text == "Bag")
        #expect(SearchWords("hats in stock").inStock)
        #expect(SearchWords("hats in stock").text == "Hat")
    }

    @Test("Arabic, with its digits, forms and article", arguments: [
        ("قمصان", "Shirt", ColorFamily?.none, Int?.none),
        ("هودي أسود", "Hoodie", .black, nil),
        ("الحقائب السوداء", "Bag", .black, nil),
        ("حذاء أبيض أقل من ٦٠", "Shoe", .white, 6000),
    ])
    func arabic(search: String, text: String, color: ColorFamily?, cents: Int?) {
        let words = SearchWords(search)
        #expect(words.text == text)
        #expect(words.colors == Set([color].compactMap(\.self)))
        #expect(words.maxPriceCents == cents)
    }

    @Test("A product's own name is never taken apart", arguments: ["Black Oversized Tee", "black", "Leather", "Zip Hoodie Navy", "sneakers"])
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
        #expect(SearchWords("short sleeve shirts").text == "short sleeve Shirt")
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
