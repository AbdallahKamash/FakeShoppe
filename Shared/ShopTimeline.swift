//
//  ShopTimeline.swift
//  FakeShoppe
//

import WidgetKit

nonisolated struct ShopEntry: TimelineEntry, Equatable {
    let date: Date
    let snapshot: WidgetSnapshot
}

/// When the widgets change by themselves: now, and the moment the sale ends. Everything
/// else is pushed by the app, so no timeline is spent on it.
nonisolated struct ShopTimeline: TimelineProvider {
    var store: SharedStore? = .group

    static func entries(for snapshot: WidgetSnapshot, now: Date) -> [ShopEntry] {
        var entries = [ShopEntry(date: now, snapshot: snapshot)]
        if let end = snapshot.saleEndsAt, end > now { entries.append(ShopEntry(date: end, snapshot: snapshot)) }
        return entries
    }

    func placeholder(in context: Context) -> ShopEntry { ShopEntry(date: .now, snapshot: .sample) }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (ShopEntry) -> Void) {
        let saved = store?.snapshot ?? WidgetSnapshot()
        completion(ShopEntry(date: .now, snapshot: context.isPreview ? saved.filledForGallery : saved))
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<ShopEntry>) -> Void) {
        completion(Timeline(entries: Self.entries(for: store?.snapshot ?? WidgetSnapshot(), now: .now), policy: .never))
    }
}

nonisolated extension WidgetSnapshot {
    /// For the widget gallery: the user's own things, with examples where there are none yet.
    var filledForGallery: WidgetSnapshot {
        let sample = Self.sample
        return WidgetSnapshot(saleEndsAt: isSaleRunning(at: .now) ? saleEndsAt : sample.saleEndsAt, delivery: delivery ?? sample.delivery,
                              picks: picks.isEmpty ? sample.picks : picks, wishlist: wishlist.isEmpty ? sample.wishlist : wishlist)
    }

    static var sample: WidgetSnapshot {
        let products = [("item4", "Denim Shirt", "$45.00"), ("item21", "White Sneakers", "$79.99"), ("item1", "Classic White T-Shirt", "$19.99")]
            .map { Product(id: $0.0, name: $0.1, price: $0.2) }
        return WidgetSnapshot(saleEndsAt: .now.addingTimeInterval(5 * 3600),
                              delivery: Delivery(id: UUID(), number: "FS-10482",
                                                 progress: DeliveryProgress(step: 3, title: "Shipped", detail: "Arrives tomorrow", symbolName: "airplane")),
                              picks: products, wishlist: products)
    }
}
