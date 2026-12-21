//
//  Catalog.swift
//  FakeShoppe
//

import Foundation

/// Read-only queries over the bundled demo catalogue (`catalog.json`). UI-free, so it can be tested.
nonisolated enum Catalog {
    private static let file = CatalogFile.bundled

    /// Every product, newest first.
    static let all: [Item] = file.items
    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    static func item(id: String) -> Item? { byID[id] }

    /// Category names in the catalogue's order.
    static let categories: [String] = file.categories.sorted { $0.sort < $1.sort }.map(\.name)

    /// Items whose name or category contains `query` (case- and diacritic-insensitive).
    /// An empty or whitespace-only query returns nothing.
    static func search(_ query: String) -> [Item] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        return all.filter {
            $0.name.localizedStandardContains(query) || $0.category.localizedStandardContains(query)
        }
    }

    static func items(in category: String) -> [Item] {
        all.filter { $0.category == category }
    }

    // Shop sections, from the catalogue's collections.
    static let newItems = collection("new-in")
    static let topProducts = collection("trending")
    static let mostPopular = collection("most-popular")
    static let justForYou = collection("picked-for-you")

    private static func collection(_ slug: String) -> [Item] {
        file.collections.first { $0.slug == slug }?.productIds.compactMap(item(id:)) ?? []
    }

    private static let flashSalePromotion = file.promotions.first { $0.slug == "flash-sale" }
    static let flashSale: [Item] = flashSalePromotion?.productIds.compactMap(item(id:)) ?? []
    static let flashSaleIDs = Set(flashSale.map(\.id))

    /// The flash-sale discount shown on sale items.
    static let flashSaleDiscount = Double(flashSalePromotion?.discountPercent ?? 0) / 100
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
