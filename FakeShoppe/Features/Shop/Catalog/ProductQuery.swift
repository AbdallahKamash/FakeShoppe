//
//  ProductQuery.swift
//  FakeShoppe
//

import Foundation

/// Where a grid of products comes from. Codable, so an open grid is restored after a relaunch.
nonisolated enum GridSource: Hashable, Codable, Sendable {
    case all
    case category(String)
    case collection(slug: String, title: String)
    case flashSale

    var title: String {
        switch self {
        case .all: String(localized: "All Products")
        case .category(let name): name.localizedTerm
        case .collection(_, let title): title.localizedTerm
        case .flashSale: String(localized: "Flash Sale")
        }
    }
}

/// What to list: a source or a search, narrowed by filters, in an order. The same
/// query runs on the server (`search_products`) and, offline, on the bundled catalog.
nonisolated struct ProductQuery: Hashable, Codable, Sendable {
    enum Sort: String, CaseIterable, Codable, Sendable, Identifiable {
        case relevance, newest, priceLow = "price_low", priceHigh = "price_high", rating
        var id: String { rawValue }
        var title: String {
            switch self {
            case .relevance: String(localized: "Recommended")
            case .newest: String(localized: "Newest")
            case .priceLow: String(localized: "Price: Low to High")
            case .priceHigh: String(localized: "Price: High to Low")
            case .rating: String(localized: "Top Rated")
            }
        }
    }

    /// The parts of the shop Search can be narrowed to.
    enum Scope: String, CaseIterable, Codable, Sendable, Identifiable {
        case all = "All", clothing = "Clothing", shoes = "Shoes", accessories = "Accessories"
        var id: String { rawValue }
        /// nil for everything.
        var categories: [String]? {
            switch self {
            case .all: nil
            case .clothing: ["Shirts", "Pants", "Hoodies"]
            case .shoes: ["Shoes"]
            case .accessories: ["Bags", "Watches", "Hats", "Accessories"]
            }
        }
    }

    var source: GridSource = .all
    var scope: Scope = .all
    var text = ""
    var sizes: Set<String> = []
    var colors: Set<ColorFamily> = []
    var maxPriceCents: Int?
    var onSale = false
    var inStock = false
    var sort: Sort = .relevance
    /// Set when the shopper asks for their exact words instead of what was understood (`SearchWords`).
    var takesWordsLiterally = false

    var trimmedText: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var filterCount: Int {
        sizes.count + colors.count + (maxPriceCents == nil ? 0 : 1) + (onSale ? 1 : 0) + (inStock ? 1 : 0)
    }

    mutating func clearFilters() {
        sizes = []
        colors = []
        maxPriceCents = nil
        onSale = false
        inStock = false
    }

    /// Runs the query on the bundled catalog.
    /// - Parameter sale: decides prices and the "On sale" filter.
    func run(sale: FlashSale = .bundled) -> [Item] {
        var items: [Item]
        switch source {
        case .all: items = Catalog.all
        case .category(let name): items = Catalog.items(in: name)
        case .collection(let slug, _): items = Catalog.collection(slug)
        case .flashSale: items = sale.isRunning ? Catalog.all.filter { sale.productIDs.contains($0.id) } : []
        }
        if let categories = scope.categories { items = items.filter { categories.contains($0.category) } }
        if !trimmedText.isEmpty {
            items = items.compactMap { item in rank(item).map { (item, $0) } }
                .enumerated()
                // Ties keep the catalog's order, so results never shuffle.
                .sorted { ($0.element.1, $0.offset) < ($1.element.1, $1.offset) }
                .map(\.element.0)
        }
        items = items.filter { matchesFilters($0, sale: sale) }
        let prices = Dictionary(items.map { ($0.id, sale.currentPriceCents(for: $0)) }, uniquingKeysWith: { first, _ in first })
        switch sort {
        case .relevance: return items
        case .newest:
            let positions = Dictionary(Catalog.all.enumerated().map { ($0.element.id, $0.offset) }, uniquingKeysWith: { first, _ in first })
            return items.sorted { positions[$0.id, default: 0] < positions[$1.id, default: 0] }
        case .priceLow: return items.sorted { (prices[$0.id]!, $0.id) < (prices[$1.id]!, $1.id) }
        case .priceHigh: return items.sorted { (-prices[$0.id]!, $0.id) < (-prices[$1.id]!, $1.id) }
        case .rating: return items.sorted { (-Catalog.details(of: $0.id).rating, $0.id) < (-Catalog.details(of: $1.id).rating, $1.id) }
        }
    }

    /// How well an item matches the text: lower is better, nil is no match.
    private func rank(_ item: Item) -> Int? {
        let text = trimmedText
        if item.name.range(of: text, options: [.caseInsensitive, .diacriticInsensitive, .anchored]) != nil { return 0 }
        if item.name.localizedStandardContains(text) { return 1 }
        if item.category.localizedStandardContains(text) { return 2 }
        if Catalog.details(of: item.id).description.localizedStandardContains(text) { return 3 }
        // The same words in another order: "shirt linen" is the Linen Shirt.
        let words = text.split(separator: " ")
        let about = "\(item.name) \(item.category) \(Catalog.details(of: item.id).description)"
        return words.count > 1 && words.allSatisfy { about.localizedStandardContains($0) } ? 4 : nil
    }

    private func matchesFilters(_ item: Item, sale: FlashSale) -> Bool {
        if onSale, sale.salePriceCents(for: item) == nil { return false }
        if let maxPriceCents, sale.currentPriceCents(for: item) > maxPriceCents { return false }
        guard !sizes.isEmpty || !colors.isEmpty || inStock else { return true }
        // Size, colour and stock have to hold for one and the same variant.
        return Catalog.details(of: item.id).variants.contains { entry in
            (sizes.isEmpty || sizes.contains(entry.variant.size))
                && (colors.isEmpty || colors.contains(ColorFamily(colorName: entry.variant.color)))
                && (!inStock || entry.stock > 0)
        }
    }
}

/// One page of a query's results, and how many there are in all.
nonisolated struct ProductPage: Hashable, Sendable {
    let items: [Item]
    let total: Int
}
