//
//  Catalog.swift
//  FakeShoppe
//

import Foundation

/// Read-only queries over the demo catalogue (`fakeItems`). UI-free, so it can be tested.
nonisolated enum Catalog {
    /// Categories in the order they first appear in the catalogue.
    static let categories: [String] = {
        var seen = Set<String>()
        return fakeItems.map(\.category).filter { seen.insert($0).inserted }
    }()

    /// Items whose name or category contains `query` (case- and diacritic-insensitive).
    /// An empty or whitespace-only query returns nothing.
    static func search(_ query: String) -> [Item] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        return fakeItems.filter {
            $0.name.localizedStandardContains(query) || $0.category.localizedStandardContains(query)
        }
    }

    static func items(in category: String) -> [Item] {
        fakeItems.filter { $0.category == category }
    }

    // Shop sections: fixed slices of the catalogue so each section shows different items.
    static var newItems: [Item] { Array(fakeItems.prefix(12)) }
    static var topProducts: [Item] { Array(fakeItems.dropFirst(15).prefix(10)) }
    static var mostPopular: [Item] { Array(fakeItems.dropFirst(25).prefix(10)) }
    static var justForYou: [Item] { Array(fakeItems.dropFirst(35).prefix(10)) }
    static let flashSale: [Item] = Array(fakeItems.dropFirst(44).prefix(12))
    static let flashSaleIDs = Set(flashSale.map(\.id))

    /// The flash-sale discount shown on sale items.
    static let flashSaleDiscount = 0.2
}

nonisolated extension Item {
    /// The price formatted as US dollars, e.g. "$19.99".
    var priceText: String { price.formatted(.currency(code: "USD")) }

    /// The flash-sale price, rounded to the cent, or nil when the item isn't on sale.
    var salePrice: Double? {
        guard Catalog.flashSaleIDs.contains(id) else { return nil }
        return (price * (1 - Catalog.flashSaleDiscount) * 100).rounded() / 100
    }

    /// What the shopper pays per unit: the sale price when there is one.
    var currentPrice: Double { salePrice ?? price }

    /// SF Symbol used as the product picture (the demo image URLs don't resolve).
    var symbolName: String {
        switch category {
        case "Shirts": return "tshirt"
        case "Hoodies": return "tshirt.fill"
        case "Pants": return "figure.walk"
        case "Shoes": return "shoe"
        case "Bags": return "bag"
        case "Watches": return "applewatch"
        case "Hats": return "hat.widebrim"
        case "Accessories": return "eyeglasses"
        default: return "shippingbox"
        }
    }
}
