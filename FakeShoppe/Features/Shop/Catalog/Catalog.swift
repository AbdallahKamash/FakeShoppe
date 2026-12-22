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

    /// "Picked for you": products from the categories someone cares about, best first
    /// (new and trending ones before the rest, taking turns between categories), then the
    /// editors' picks. A favourite chosen in onboarding counts 3, each saved item 2, each
    /// recently viewed item 1. With nothing to go on it is the editors' picks.
    static func pickedForYou(favorites: [String], saved: [String] = [], viewed: [String] = [], limit: Int = 12) -> [Item] {
        var scores: [String: Int] = [:]
        var order: [String] = []
        for (names, points) in [(favorites, 3), (saved, 2), (viewed, 1)] {
            for name in names where categories.contains(name) {
                if scores[name] == nil { order.append(name) }
                scores[name, default: 0] += points
            }
        }
        // Equal scores keep the order they came in: favourites, then saved, then viewed.
        let liked = order.enumerated()
            .sorted { (-scores[$0.element]!, $0.offset) < (-scores[$1.element]!, $1.offset) }
            .map(\.element)
        guard !liked.isEmpty else { return justForYou }
        let featured = Set((newItems + topProducts + mostPopular).map(\.id))
        let queues = liked.map { category in
            items(in: category).enumerated()
                .sorted { (featured.contains($0.element.id) ? 0 : 1, $0.offset) < (featured.contains($1.element.id) ? 0 : 1, $1.offset) }
                .map(\.element)
        }
        var picked: [Item] = []
        var round = 0
        while picked.count < limit, queues.contains(where: { round < $0.count }) {
            for queue in queues where round < queue.count && picked.count < limit {
                picked.append(queue[round])
            }
            round += 1
        }
        for item in justForYou where picked.count < limit && !picked.contains(item) {
            picked.append(item)
        }
        return picked
    }

    static func collection(_ slug: String) -> [Item] {
        collections.first { $0.slug == slug }?.productIDs.compactMap(item(id:)) ?? []
    }

    /// The bundled collections, in order.
    static let collections: [ShopCollection] = file.collections.map {
        ShopCollection(slug: $0.slug, title: $0.title, subtitle: $0.subtitle, productIDs: $0.productIds)
    }

    static let announcements: [Announcement] = file.announcements

    /// What the product page needs beyond an `Item`.
    struct Details: Sendable {
        let slug: String
        let description: String
        let rating: Double
        let ratingCount: Int
        let imageAlt: String?
        let variants: [VariantStock]
        let reviews: [CatalogFile.Review]
    }

    private static let detailsByID = Dictionary(uniqueKeysWithValues: file.products.map { product in
        (product.id, Details(slug: product.slug, description: product.description, rating: product.rating,
                             ratingCount: product.ratingCount, imageAlt: product.imageAlt,
                             variants: product.variants.map {
                                 VariantStock(variant: ItemVariant(size: $0.size, color: $0.color), stock: $0.stock)
                             }, reviews: product.reviews))
    })

    static func details(of id: String) -> Details {
        detailsByID[id] ?? Details(slug: id, description: "", rating: 0, ratingCount: 0, imageAlt: nil, variants: [], reviews: [])
    }

    /// The demo reviews, newest first.
    static func reviews(of id: String, now: Date = .now) -> [ProductReview] {
        details(of: id).reviews.enumerated().map { index, review in
            ProductReview(id: "\(id)-\(index)", author: review.author, rating: review.rating, text: review.text,
                          date: now.addingTimeInterval(-Double(review.daysOld) * 86_400))
        }
    }

    /// "You may also like": the same category, nearest in price first.
    static func related(to item: Item, limit: Int = 8) -> [Item] {
        Array(items(in: item.category)
            .filter { $0.id != item.id }
            .sorted { (abs($0.priceCents - item.priceCents), $0.id) < (abs($1.priceCents - item.priceCents), $1.id) }
            .prefix(limit))
    }

    /// Every colour name in the catalog, once each.
    static let colorNames: [String] = Set(file.products.flatMap { $0.variants.map(\.color) }).sorted()

    /// Every size in the catalog, once each.
    static let sizes: [String] = Set(file.products.flatMap { $0.variants.map(\.size) }).sorted()

    private static let flashSalePromotion = file.promotions.first { $0.slug == "flash-sale" }
    static let flashSale: [Item] = flashSalePromotion?.productIds.compactMap(item(id:)) ?? []
    static let flashSaleIDs = Set(flashSale.map(\.id))

    static let flashSalePercent = flashSalePromotion?.discountPercent ?? 0
}

nonisolated extension Item {
    /// The price formatted as US dollars, e.g. "$19.99".
    var priceText: String { price.formatted(.currency(code: "USD")) }

    /// The list price in whole cents.
    var priceCents: Int { Int((price * 100).rounded()) }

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
