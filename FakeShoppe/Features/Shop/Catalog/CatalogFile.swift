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
        let reviews: [Review]
    }

    /// A made-up review, so product pages have something to show.
    struct Review: Decodable, Sendable {
        let author: String
        let rating: Int
        let text: String
        let daysOld: Int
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
    let announcements: [Announcement]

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
    /// A product without its own photo borrows one (see `borrowedPhoto(for:)`).
    var items: [Item] {
        let names = Dictionary(uniqueKeysWithValues: categories.map { ($0.slug, $0.name) })
        let photosByCategory = Dictionary(grouping: products.filter { $0.imageUrl != nil }, by: \.category)
            .mapValues { $0.compactMap(\.imageUrl) }
        let allPhotos = products.compactMap(\.imageUrl)
        return products.map {
            // Borrowing from a neighbour skips its first photo, the one on its category
            // tile, so two tiles side by side don't show the same picture.
            let pool = photosByCategory[$0.category]
                ?? Self.nearestCategory[$0.category].flatMap { photosByCategory[$0] }.map { $0.count > 1 ? Array($0.dropFirst()) : $0 }
                ?? allPhotos
            let photo = $0.imageUrl ?? Self.borrowedPhoto(for: $0.id, from: pool)
            return Item(id: $0.id, name: $0.name, price: Double($0.priceCents) / 100, imageUrl: photo,
                        category: names[$0.category] ?? $0.category)
        }
    }

    /// Where a category with no photos of its own borrows from: the look closest to it.
    private static let nearestCategory = ["hoodies": "shirts", "accessories": "bags", "pants": "shirts"]

    /// Until every product has its own photo, one without borrows a photo from its
    /// category, else the nearest one (`nearestCategory`), else any photo at all, so no
    /// spot is ever left without a picture. The pick looks random but is fixed
    /// per product, so photos don't shuffle between launches. Borrowed photos are only
    /// shown: credits and the database list each product's own photo alone.
    private static func borrowedPhoto(for id: String, from pool: [URL]) -> URL? {
        guard !pool.isEmpty else { return nil }
        // FNV-1a: stable across launches, unlike `hashValue`.
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in id.utf8 {
            hash = (hash ^ UInt64(byte)) &* 0x100000001b3
        }
        return pool[Int(hash % UInt64(pool.count))]
    }
}
