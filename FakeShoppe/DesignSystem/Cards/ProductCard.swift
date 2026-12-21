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
    /// Names the rail or grid, so the zoom starts from this card when a product shows twice.
    var sourceID = ""
    var showsQuickAdd = true

    @Environment(Router.self) private var router
    @Environment(\.flashSale) private var flashSale
    @Environment(\.zoomNamespace) private var zoomNamespace
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var fixedWidth: CGFloat? {
        guard case .rail(let width) = style else { return nil }
        return dynamicTypeSize.isAccessibilitySize ? max(width, 240) : width
    }

    var body: some View {
        Button {
            router.openProduct(item.id, from: zoomID)
        } label: {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                ProductImage(item: item, cornerRadius: Radius.lg)
                    .aspectRatio(4 / 5, contentMode: .fit)
                    .zoomSource(zoomID, in: zoomNamespace)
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
        .overlay(alignment: .top) {
            // Laid over the photo's bottom corner without covering the card's own button.
            Color.clear
                .aspectRatio(4 / 5, contentMode: .fit)
                .allowsHitTesting(false)
                .overlay(alignment: .bottomTrailing) { if showsQuickAdd { QuickAddButton(item: item) } }
        }
    }

    private var zoomID: String { "\(sourceID)-\(item.id)" }

    private var accessibilityLabel: String {
        var parts = [item.name, Money.text(flashSale.currentPriceCents(for: item))]
        if flashSale.salePriceCents(for: item) != nil { parts.append("on sale, was \(item.priceText)") }
        return parts.joined(separator: ", ")
    }
}

#Preview("Cards and rows") {
    ScrollView {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            ProductScroller(id: "new", items: Catalog.newItems)
            ProductScroller(id: "sale", items: Catalog.flashSale)
            ProductRow(item: Catalog.all[0]).padding(.horizontal)
            ProductScroller(id: "empty", items: [], emptyMessage: "Items you view will show here.")
        }
    }
    .background(Color.ground)
    .previewEnvironment()
}
