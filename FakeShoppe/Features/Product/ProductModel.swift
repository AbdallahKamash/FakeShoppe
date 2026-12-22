//
//  ProductModel.swift
//  FakeShoppe
//

import Foundation
import Observation
import os

/// What a product page loads: the server's stock and the reviews.
@Observable
final class ProductModel {
    let item: Item
    var selection: VariantSelection
    private(set) var reviews: ViewState<[ProductReview]> = .idle

    init(item: Item) {
        self.item = item
        selection = VariantSelection(stock: Catalog.details(of: item.id).variants)
    }

    func load(from service: any CatalogService) async {
        // Started here, so both requests run side by side.
        let stock = Task { await VariantSelection.latestStock(of: item.id, from: service) }
        await loadReviews(from: service)
        if let latest = await stock.value { selection.stock = latest }
    }

    func loadReviews(from service: any CatalogService) async {
        if reviews.value == nil { reviews = .loading }
        do {
            reviews = .loaded(try await service.reviews(of: item.id))
        } catch {
            guard !Task.isCancelled else { return }
            Logger.app.error("Loading reviews failed: \(String(describing: error), privacy: .public)")
            // The bundled reviews are the same ones the server starts with.
            if reviews.value == nil { reviews = .loaded(Catalog.reviews(of: item.id)) }
        }
    }

    /// The average shown under the name.
    var rating: Double {
        reviews.value.map { ReviewSummary($0).average } ?? Catalog.details(of: item.id).rating
    }

    /// Materials and washing, by category; made up, like the products.
    static func care(for category: String) -> String {
        switch category {
        case "Shirts", "Pants", "Hoodies":
            String(localized: "Machine wash cold with similar colours, inside out. Tumble dry low or hang to dry. Don't bleach.")
        case "Shoes":
            String(localized: "Wipe with a damp cloth and let them dry away from heat. Keep them out of the washing machine.")
        case "Watches":
            String(localized: "Wipe with a soft, dry cloth. Splash resistant; take it off before swimming.")
        default:
            String(localized: "Spot clean with a damp cloth and mild soap. Store dry and out of direct sun.")
        }
    }
}
