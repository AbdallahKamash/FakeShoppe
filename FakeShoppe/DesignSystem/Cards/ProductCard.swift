//
//  ProductCard.swift
//  FakeShoppe
//

import SwiftUI

/// The product photo, or the category symbol until photos exist. Decorative
/// (the card or page names the product), so hidden from VoiceOver.
struct ProductImage: View {
    let item: Item
    var cornerRadius: CGFloat = Radius.sm

    var body: some View {
        RemoteImage(url: item.imageUrl, fallbackSymbol: item.symbolName)
            .clipShape(RoundedRectangle(cornerRadius))
            .accessibilityHidden(true)
    }
}

/// A product card: 4:5 photo with a wishlist heart, name and price (see DESIGN.md → Components).
///
/// - `.rail(width:)` for horizontal rails; widens at accessibility text sizes.
/// - `.grid` fills its grid column.
///
/// Tapping the card opens the product page. The heart is its own button
/// (never nested inside the card's button), with a 44 pt target.
struct ProductCard: View {
    enum Style: Equatable {
        case rail(width: CGFloat)
        case grid
    }

    let item: Item
    var style: Style = .rail(width: 150)

    @EnvironmentObject private var router: Router
    @Environment(ShopStore.self) private var shop
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var fixedWidth: CGFloat? {
        guard case .rail(let width) = style else { return nil }
        return dynamicTypeSize.isAccessibilitySize ? max(width, 240) : width
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Button {
                router.push(.product(id: item.id))
            } label: {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    ProductImage(item: item, cornerRadius: Radius.lg)
                        .aspectRatio(4 / 5, contentMode: .fit)
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text(item.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.textPrimary)
                            .lineLimit(dynamicTypeSize.isAccessibilitySize ? 3 : 2, reservesSpace: true)
                            .multilineTextAlignment(.leading)
                        PriceView(item: item)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityHint("Opens the product page")
            .accessibilityAddTraits(.isButton)
        }
        .frame(width: fixedWidth, alignment: .leading)
        .overlay(alignment: .topTrailing) {
            WishlistHeart(item: item)
        }
    }

    private var accessibilityLabel: String {
        var parts = [item.name, item.currentPrice.formatted(.currency(code: "USD"))]
        if item.salePrice != nil { parts.append("on sale, was \(item.priceText)") }
        return parts.joined(separator: ", ")
    }
}

/// The heart on a product card: toggles the item in the wishlist.
struct WishlistHeart: View {
    let item: Item
    @Environment(ShopStore.self) private var shop

    var body: some View {
        let isSaved = shop.isWishlisted(item.id)
        Button(isSaved ? "Remove from Wishlist" : "Add to Wishlist",
               systemImage: isSaved ? "heart.fill" : "heart") {
            withMotion(.quick) { shop.toggleWishlist(item.id) }
        }
        .labelStyle(.iconOnly)
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(isSaved ? Color.brand : Color.textPrimary)
        .frame(width: 32, height: 32)
        .background(Color.surface.opacity(0.9), in: Circle())
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
        .padding(Spacing.xxs)
        .sensoryFeedback(.selection, trigger: isSaved)
        .accessibilityValue(Text(item.name))
    }
}

/// A horizontal rail of product cards. Shows `emptyMessage` when there are no items.
struct ProductScroller: View {
    let items: [Item]
    var cardWidth: CGFloat = 150
    var emptyMessage: String = "Nothing here yet."

    var body: some View {
        if items.isEmpty {
            Text(emptyMessage)
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.sm)
        } else {
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: Spacing.md) {
                    ForEach(items) { item in
                        ProductCard(item: item, style: .rail(width: cardWidth))
                    }
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.sm)
            }
            .scrollIndicators(.hidden)
        }
    }
}

/// A list row for a product: picture, name, detail and price.
struct ProductRow: View {
    let item: Item
    var detail: String? = nil
    /// Shown on the right instead of the unit price, e.g. a Bag line's total.
    var price: String? = nil

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // At accessibility text sizes a single row has no room, so stack picture, name and price.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.sm))
            : AnyLayout(HStackLayout(spacing: Spacing.md))
        layout {
            ProductImage(item: item, cornerRadius: Radius.md)
                .frame(width: 56, height: 70)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(item.name)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)
                Text(detail ?? item.category)
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            }
            if !dynamicTypeSize.isAccessibilitySize {
                Spacer(minLength: Spacing.sm)
            }
            if let price {
                Text(price)
                    .font(.price.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)
            } else {
                PriceView(item: item, showsDiscount: false)
            }
        }
        .padding(.vertical, Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Cards and rows") {
    ScrollView {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            ProductScroller(items: Catalog.newItems)
            ProductScroller(items: Catalog.flashSale)
            ProductRow(item: fakeItems[0]).padding(.horizontal)
            ProductScroller(items: [], emptyMessage: "Items you view will show here.")
        }
    }
    .background(Color.ground)
    .previewEnvironment()
}
