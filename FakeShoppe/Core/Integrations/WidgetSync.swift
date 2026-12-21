//
//  WidgetSync.swift
//  FakeShoppe
//

import UIKit
import WidgetKit
import os

/// Copies what the widgets show into the shared folder, photos included.
@MainActor
enum WidgetSync {
    static let productCount = 3

    static func snapshot(shop: ShopStore, favorites: [String], orders: [Order], sale: FlashSale) -> WidgetSnapshot {
        func products(_ items: [Item]) -> [WidgetSnapshot.Product] {
            items.prefix(productCount).map { .init(id: $0.id, name: $0.name, price: Money.text(sale.currentPriceCents(for: $0))) }
        }
        let active = orders.filter(\.status.isActive).max { $0.placedAt < $1.placedAt }
        return WidgetSnapshot(
            saleEndsAt: sale.isRunning ? sale.endsAt : nil,
            delivery: active.flatMap { order in order.progress.map { .init(id: order.id, number: order.number, progress: $0) } },
            picks: products(Catalog.pickedForYou(favorites: favorites, saved: shop.wishlistItems.map(\.category), viewed: shop.recentlyViewedItems.map(\.category))),
            wishlist: products(shop.wishlistItems))
    }

    /// Saves `snapshot` and refreshes the widgets, only when something they show changed.
    static func write(_ snapshot: WidgetSnapshot, to store: SharedStore? = .group) async {
        guard let store else { return }
        var addedPhoto = false
        for product in snapshot.picks + snapshot.wishlist {
            guard !FileManager.default.fileExists(atPath: store.photoURL(of: product.id).path(percentEncoded: false)),
                  let url = Catalog.item(id: product.id)?.imageUrl,
                  let jpeg = try? await ImagePipeline.shared.image(for: url, maxPixels: 500).jpegData(compressionQuality: 0.8) else { continue }
            guard !Task.isCancelled else { return }
            try? store.savePhoto(jpeg, of: product.id)
            addedPhoto = true
        }
        guard !Task.isCancelled, addedPhoto || store.snapshot != snapshot else { return }
        do {
            try store.save(snapshot)
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            Logger.app.error("Updating the widgets failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// Applies hearts tapped in the wishlist widget.
    static func takeHearts(into shop: ShopStore, from store: SharedStore? = .group) {
        for (id, isSaved) in store?.takePendingHearts() ?? [:] where shop.isWishlisted(id) != isSaved {
            shop.toggleWishlist(id)
        }
    }
}
