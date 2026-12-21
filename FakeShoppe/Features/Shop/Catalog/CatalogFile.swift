//
//  CatalogFile.swift
//  FakeShoppe
//

import Foundation

/// `catalog.json`, bundled with the app: the one source of the demo catalog.
/// `scripts/generate_seed.py` turns the same file into the database seed, so the
/// offline catalog and the server's can't drift apart.
nonisolated struct CatalogFile: Decodable, Sendable {
    struct Category: Decodable, Sendable {
        let slug: String
        let name: String
        let sort: Int
    }

    struct Variant: Decodable, Sendable, Hashable {
        let size: String
        let color: String
        let stock: Int
    }

    struct Product: Decodable, Sendable {
        let id: String
        let slug: String
        let name: String
        let category: String
        let priceCents: Int
        let description: String
        let rating: Double
        let ratingCount: Int
        /// The product photo, hotlinked from Unsplash; nil until one is picked.
        let imageUrl: URL?
        let imageAlt: String?
        let imageCredit: PhotoCredit?
        let variants: [Variant]
    }

    /// Who took a product photo, and its page on Unsplash.
    struct PhotoCredit: Decodable, Sendable, Hashable {
        let photographer: String
        let sourceUrl: URL
    }

    /// The products that show a photo, with its credit, in catalog order.
    var photoCredits: [(product: String, credit: PhotoCredit)] {
        products.compactMap { product in product.imageCredit.map { (product.name, $0) } }
    }

    struct Collection: Decodable, Sendable {
        let slug: String
        let title: String
        let subtitle: String
        let productIds: [String]
    }

    struct Promotion: Decodable, Sendable {
        let slug: String
        let title: String
        let discountPercent: Int
        let durationHours: Int
        let productIds: [String]
    }

    let currency: String
    let categories: [Category]
    let products: [Product]
    let collections: [Collection]
    let promotions: [Promotion]

    /// The copy in the app bundle. A missing or broken file is a build mistake,
    /// caught by the catalog tests, so this stops the app rather than showing an empty shop.
    static let bundled: CatalogFile = {
        guard let url = Bundle.main.url(forResource: "catalog", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(CatalogFile.self, from: data) else {
            preconditionFailure("catalog.json is missing from the app bundle or doesn't decode")
        }
        return file
    }()

    /// The products as the app's `Item`s, in the file's order, with category names.
    var items: [Item] {
        let names = Dictionary(uniqueKeysWithValues: categories.map { ($0.slug, $0.name) })
        return products.map {
            Item(id: $0.id, name: $0.name, price: Double($0.priceCents) / 100, imageUrl: $0.imageUrl,
                 category: names[$0.category] ?? $0.category)
        }
    }
}
