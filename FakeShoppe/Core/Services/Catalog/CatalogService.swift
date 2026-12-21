//
//  CatalogService.swift
//  FakeShoppe
//

import Foundation

/// The shop's content: collections, announcements, stock and product search.
/// Live: `SupabaseCatalogService`; fake and offline: `BundledCatalogService`.
protocol CatalogService: AnyObject {
    func collections() async throws -> [ShopCollection]
    func announcements() async throws -> [Announcement]
    /// Sizes and colours with their stock, in the catalog's order.
    func variants(of productID: String) async throws -> [VariantStock]
    /// Newest first.
    func reviews(of productID: String) async throws -> [ProductReview]
    func products(_ query: ProductQuery, offset: Int, limit: Int) async throws -> ProductPage
}
