//
//  BundledCatalogService.swift
//  FakeShoppe
//

import Foundation

/// A `CatalogService` over the catalog bundled with the app: the offline demo, previews
/// and tests, and what the live service falls back to for a search without a network.
final class BundledCatalogService: CatalogService {
    enum Call: Hashable { case collections, announcements, variants, reviews, products }

    /// Calls that fail while listed here, so tests can break one section at a time.
    var failing: Set<Call> = []
    private(set) var productCalls: [ProductQuery] = []
    /// Makes a search take a while, for cancellation tests.
    var searchDelay: Duration = .zero

    private func check(_ call: Call) throws {
        if failing.contains(call) { throw URLError(.notConnectedToInternet) }
    }

    func collections() async throws -> [ShopCollection] {
        try check(.collections)
        return Catalog.collections
    }

    func announcements() async throws -> [Announcement] {
        try check(.announcements)
        return Catalog.announcements
    }

    func variants(of productID: String) async throws -> [VariantStock] {
        try check(.variants)
        return Catalog.details(of: productID).variants
    }

    /// Reviews written in this run, as the server would keep them.
    var newReviews: [String: [ProductReview]] = [:]

    func reviews(of productID: String) async throws -> [ProductReview] {
        try check(.reviews)
        return (newReviews[productID] ?? []) + Catalog.reviews(of: productID)
    }

    func products(_ query: ProductQuery, offset: Int, limit: Int) async throws -> ProductPage {
        productCalls.append(query)
        if searchDelay > .zero { try await Task.sleep(for: searchDelay) }
        try check(.products)
        return Self.page(of: query, offset: offset, limit: limit)
    }

    static func page(of query: ProductQuery, sale: FlashSale = .bundled, offset: Int, limit: Int) -> ProductPage {
        let all = query.run(sale: sale)
        return ProductPage(items: Array(all.dropFirst(offset).prefix(limit)), total: all.count)
    }
}
