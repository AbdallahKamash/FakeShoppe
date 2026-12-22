//
//  ProductWidgets.swift
//  FakeShoppe
//

import AppIntents
import SwiftUI
import WidgetKit

struct PicksWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKind.picks, provider: ShopTimeline()) { entry in
            ProductsWidgetView(title: String(localized: "Picked for You"), products: entry.snapshot.picks, empty: String(localized: "Open FakeShoppe to see your picks."), showsHearts: false)
                .containerBackground(Color.ground, for: .widget)
        }
        .configurationDisplayName("Picked for You")
        .description("Products chosen from what you like.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

struct WishlistWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKind.wishlist, provider: ShopTimeline()) { entry in
            ProductsWidgetView(title: String(localized: "Wishlist"), products: entry.snapshot.wishlist, empty: String(localized: "Tap a heart in FakeShoppe to save something."), showsHearts: true)
                .containerBackground(Color.ground, for: .widget)
        }
        .configurationDisplayName("Wishlist")
        .description("What you saved. Tap a heart to remove it.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

struct ProductsWidgetView: View {
    let title: String
    let products: [WidgetSnapshot.Product]
    let empty: String
    let showsHearts: Bool
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if products.isEmpty {
            VStack(spacing: Spacing.xs) {
                Text(title).font(.section)
                Text(empty).font(.footnote).foregroundStyle(Color.textSecondary).multilineTextAlignment(.center)
            }
            .padding()
        } else if family == .systemSmall {
            photo(products[0], showsName: true).widgetURL(ShopLink.product(products[0].id))
        } else {
            HStack(spacing: Spacing.sm) {
                ForEach(products.prefix(3)) { product in
                    Link(destination: ShopLink.product(product.id)) {
                        photo(product, showsName: false).clipShape(RoundedRectangle(cornerRadius: Radius.lg))
                    }
                    .overlay(alignment: .topTrailing) { if showsHearts { heart(product) } }
                }
            }
            .padding(Spacing.md)
        }
    }

    private func photo(_ product: WidgetSnapshot.Product, showsName: Bool) -> some View {
        ProductPhoto(id: product.id)
            .overlay {
                // A two-line name starts near the middle, so the dark has to be there already.
                LinearGradient(stops: showsName
                               ? [.init(color: .clear, location: 0.1), .init(color: .black.opacity(0.6), location: 0.45), .init(color: .black.opacity(0.85), location: 1)]
                               : [.init(color: .clear, location: 0.5), .init(color: .black.opacity(0.65), location: 0.8), .init(color: .black.opacity(0.8), location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 0) {
                    if showsName { Text(product.name).font(.headline).lineLimit(2) }
                    Text(product.price).font(.footnote.weight(.semibold))
                }
                .foregroundStyle(Color.onBrand)
                .padding(showsName ? Spacing.lg : Spacing.sm)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(product.name), \(product.price)")
    }

    private func heart(_ product: WidgetSnapshot.Product) -> some View {
        let isSaved = SharedStore.group?.isSaved(product.id) ?? true
        return Button(intent: ToggleHeartIntent(productID: product.id)) {
            Image(systemName: isSaved ? "heart.fill" : "heart")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSaved ? Color.brand : Color.textPrimary)
                .frame(width: 32, height: 32)
                .background(Color.surface.opacity(0.9), in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isSaved ? "Remove \(product.name) from Wishlist" : "Add \(product.name) to Wishlist")
    }
}

#Preview(as: .systemMedium) { WishlistWidget() } timeline: { ShopEntry(date: .now, snapshot: .sample) }
