//
//  SupabaseCatalogService.swift
//  FakeShoppe
//

import Foundation
import Supabase

final class SupabaseCatalogService: CatalogService {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func collections() async throws -> [ShopCollection] {
        struct Row: Decodable, Sendable {
            struct Product: Decodable, Sendable {
                let productId: String
                let sort: Int
                enum CodingKeys: String, CodingKey { case productId = "product_id", sort }
            }
            let slug: String
            let title: String
            let subtitle: String
            let products: [Product]
            enum CodingKeys: String, CodingKey { case slug, title, subtitle, products = "collection_products" }
        }
        let rows: [Row] = try await client.from("collections")
            .select("slug, title, subtitle, collection_products(product_id, sort)")
            .order("sort")
            .execute()
            .value
        return rows.map { row in
            ShopCollection(slug: row.slug, title: row.title, subtitle: row.subtitle,
                           productIDs: row.products.sorted { $0.sort < $1.sort }.map(\.productId))
        }
    }

    func announcements() async throws -> [Announcement] {
        try await client.from("announcements")
            .select("slug, title, message, action_title, link")
            .order("sort")
            .execute()
            .value
    }

    func variants(of productID: String) async throws -> [VariantStock] {
        struct Row: Decodable, Sendable { let size: String; let color: String; let stock: Int }
        let rows: [Row] = try await client.from("product_variants")
            .select("size, color, stock")
            .eq("product_id", value: productID)
            .execute()
            .value
        // The table has no order of its own; the bundled catalog lists sizes small to large.
        let order = Catalog.details(of: productID).variants.map(\.variant)
        return rows
            .map { VariantStock(variant: ItemVariant(size: $0.size, color: $0.color), stock: $0.stock) }
            .sorted { (order.firstIndex(of: $0.variant) ?? .max) < (order.firstIndex(of: $1.variant) ?? .max) }
    }

    func reviews(of productID: String) async throws -> [ProductReview] {
        struct Row: Decodable, Sendable {
            let id: UUID
            let authorName: String
            let rating: Int
            let body: String
            let createdAt: Date
            enum CodingKeys: String, CodingKey { case id, authorName = "author_name", rating, body, createdAt = "created_at" }
        }
        let rows: [Row] = try await client.from("product_reviews")
            .select("id, author_name, rating, body, created_at")
            .eq("product_id", value: productID)
            .order("created_at", ascending: false)
            .limit(100)
            .execute()
            .value
        return rows.map { ProductReview(id: $0.id.uuidString, author: $0.authorName, rating: $0.rating, text: $0.body, date: $0.createdAt) }
    }

    private nonisolated struct SearchParameters: Encodable, Sendable {
        let query: String
        let category_names: [String]?
        let collection: String?
        let on_sale: Bool
        let in_stock: Bool
        let max_price: Int?
        let sizes: [String]?
        let colors: [String]?
        let sort_by: String
        let page_limit: Int
        let page_offset: Int
    }

    func products(_ query: ProductQuery, offset: Int, limit: Int) async throws -> ProductPage {
        struct Row: Decodable, Sendable {
            let productId: String
            let total: Int
            enum CodingKeys: String, CodingKey { case productId = "product_id", total }
        }
        var categories = query.scope.categories
        var collection: String?
        var onSale = query.onSale
        switch query.source {
        case .all: break
        case .category(let name): categories = [name]
        case .collection(let slug, _): collection = slug
        case .flashSale: onSale = true
        }
        // The server knows the catalog's own colour names, so a family is sent as its members.
        let colors = query.colors.isEmpty ? nil : Catalog.colorNames.filter { query.colors.contains(ColorFamily(colorName: $0)) }
        let rows: [Row] = try await client.rpc("search_products", params: SearchParameters(
            query: query.trimmedText, category_names: categories, collection: collection, on_sale: onSale,
            in_stock: query.inStock, max_price: query.maxPriceCents,
            sizes: query.sizes.isEmpty ? nil : query.sizes.sorted(), colors: colors,
            sort_by: query.sort.rawValue, page_limit: limit, page_offset: offset))
            .execute()
            .value
        return ProductPage(items: rows.compactMap { Catalog.item(id: $0.productId) }, total: rows.first?.total ?? 0)
    }
}
