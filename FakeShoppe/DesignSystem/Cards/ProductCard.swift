//
//  ProductCard.swift
//  FakeShoppe
//

import SwiftUI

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

    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var fixedWidth: CGFloat? {
        guard case .rail(let width) = style else { return nil }
        return dynamicTypeSize.isAccessibilitySize ? max(width, 240) : width
    }

    var body: some View {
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
                        // Two lines reserved so grid rows line up; at accessibility sizes cards stack, so no reserve.
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? 3 : 2, reservesSpace: !dynamicTypeSize.isAccessibilitySize)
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

#Preview("Cards and rows") {
    ScrollView {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            ProductScroller(items: Catalog.newItems)
            ProductScroller(items: Catalog.flashSale)
            ProductRow(item: Catalog.all[0]).padding(.horizontal)
            ProductScroller(items: [], emptyMessage: "Items you view will show here.")
        }
    }
    .background(Color.ground)
    .previewEnvironment()
}
