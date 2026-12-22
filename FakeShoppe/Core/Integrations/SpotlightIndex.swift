//
//  SpotlightIndex.swift
//  FakeShoppe
//

import CoreSpotlight
import UniformTypeIdentifiers
import os

/// Puts products and the user's orders in Spotlight. An item's id is the link it opens.
@MainActor
enum SpotlightIndex {
    nonisolated static let products = "products", orders = "orders"

    static func item(for product: Item) -> CSSearchableItem {
        let details = CSSearchableItemAttributeSet(contentType: .content)
        details.title = product.name
        details.contentDescription = "\(product.category) · \(product.priceText)"
        details.keywords = [product.category, "FakeShoppe"]
        details.thumbnailURL = SharedStore.group.map { $0.photoURL(of: product.id) }
        return CSSearchableItem(uniqueIdentifier: ShopLink.product(product.id).absoluteString, domainIdentifier: products, attributeSet: details)
    }

    static func item(for order: Order) -> CSSearchableItem {
        let details = CSSearchableItemAttributeSet(contentType: .content)
        details.title = String(localized: "Order \(order.number)")
        details.contentDescription = "\(order.status.title) · \(order.statusDetail)"
        details.keywords = ["order", "delivery", "FakeShoppe"]
        return CSSearchableItem(uniqueIdentifier: ShopLink.order(order.id).absoluteString, domainIdentifier: orders, attributeSet: details)
    }

    static func index(_ products: [Item]) async {
        await run { try await CSSearchableIndex.default().indexSearchableItems(products.map(item(for:))) }
    }

    /// Replaces the orders, so none of a previous account's stay findable.
    static func index(_ orders: [Order]) async {
        await run {
            try await CSSearchableIndex.default().deleteSearchableItems(withDomainIdentifiers: [Self.orders])
            if !orders.isEmpty { try await CSSearchableIndex.default().indexSearchableItems(orders.map(item(for:))) }
        }
    }

    private static func run(_ change: () async throws -> Void) async {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        do { try await change() } catch {
            Logger.app.error("Spotlight wasn't updated: \(String(describing: error), privacy: .public)")
        }
    }
}
