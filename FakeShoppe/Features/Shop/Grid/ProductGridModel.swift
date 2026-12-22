//
//  ProductGridModel.swift
//  FakeShoppe
//

import Foundation
import Observation
import os

/// A list of products that loads 24 at a time, for "See all", categories and search.
/// Without a network it runs the same query on the bundled catalog.
@Observable
final class ProductGridModel {
    static let pageSize = 24

    var query: ProductQuery
    /// Today's sale, for prices when the phone answers instead of the server.
    @ObservationIgnored var sale: FlashSale = .bundled
    private(set) var items: [Item] = []
    /// How many products match in all, loaded or not.
    private(set) var total = 0
    private(set) var isLoading = true
    private(set) var isLoadingMore = false
    /// True when the results came from the device because the server couldn't be reached.
    private(set) var isOffline = false

    init(query: ProductQuery) {
        self.query = query
    }

    var hasMore: Bool { items.count < total }

    /// Loads the first page. Call from `.task(id: model.query)`: a newer query cancels
    /// this one, and an answer that arrives late is dropped, so results never go backwards.
    /// - Parameter debounce: waited first, so typing doesn't search on every letter.
    func load(from service: any CatalogService, debounce: Duration = .zero) async {
        let wanted = query
        isLoading = true
        if debounce > .zero {
            try? await Task.sleep(for: debounce)
            guard !Task.isCancelled else { return }
        }
        let (page, offline) = await fetch(wanted, offset: 0, from: service)
        guard !Task.isCancelled, wanted == query else { return }
        items = page.items
        total = page.total
        isOffline = offline
        isLoading = false
    }

    /// Loads the next page, once at a time.
    func loadMore(from service: any CatalogService) async {
        guard hasMore, !isLoading, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        let wanted = query
        let (page, _) = await fetch(wanted, offset: items.count, from: service)
        guard wanted == query else { return }
        let known = Set(items.map(\.id))
        let new = page.items.filter { !known.contains($0.id) }
        items += new
        // Nothing new means the catalog shrank meanwhile: stop asking.
        total = new.isEmpty ? items.count : page.total
    }

    private func fetch(_ query: ProductQuery, offset: Int, from service: any CatalogService) async -> (ProductPage, offline: Bool) {
        let query = query.resolved
        do {
            let page = try await service.products(query, offset: offset, limit: Self.pageSize)
            // The server looks for the words side by side; the phone also finds them apart.
            // Not for "in stock": the phone doesn't know what is left.
            if page.total == 0, query.trimmedText.contains(" "), !query.inStock {
                return (BundledCatalogService.page(of: query, sale: sale, offset: 0, limit: Catalog.all.count), false)
            }
            return (page, false)
        } catch {
            if !Task.isCancelled {
                Logger.app.error("Loading products failed, using the bundled catalog: \(String(describing: error), privacy: .public)")
            }
            return (BundledCatalogService.page(of: query, sale: sale, offset: offset, limit: Self.pageSize), true)
        }
    }
}
