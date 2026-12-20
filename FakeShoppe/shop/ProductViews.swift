//
//  ProductViews.swift
//  FakeShoppe
//

import SwiftUI

/// The product "photo": the category symbol on a soft tile. Decorative, so hidden from VoiceOver.
struct ProductImage: View {
    let item: Item
    var cornerRadius: CGFloat = 9

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(Color.neutralSubtle)
            .overlay {
                GeometryReader { proxy in
                    Image(systemName: item.symbolName)
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(Color.brandPrimary)
                        .padding(proxy.size.width * 0.25)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                }
            }
            .accessibilityHidden(true)
    }
}

/// A tappable product card (picture, name, price) that opens the product page.
struct ProductCard: View {
    let item: Item
    var width: CGFloat = 140
    @EnvironmentObject private var router: Router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Wider at accessibility text sizes, so names and prices have room.
    private var cardWidth: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? max(width, 240) : width
    }

    var body: some View {
        Button {
            router.push(.product(id: item.id))
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                ProductImage(item: item)
                    .frame(width: cardWidth, height: cardWidth)
                    .shadow(color: Color.neutralSubtle, radius: 6)
                Text(item.name)
                    .font(.nunitoSans(12))
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? 3 : 2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(item.priceText)
                    .font(.raleway(17).bold())
                    // A price never wraps; it shrinks a little instead.
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(width: cardWidth, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(item.name), \(item.priceText)")
        .accessibilityHint("Opens the product page")
    }
}

/// A horizontal row of product cards. Shows `emptyMessage` when there are no items.
struct ProductScroller: View {
    let items: [Item]
    var cardWidth: CGFloat = 120
    var emptyMessage: String = "Nothing here yet."

    var body: some View {
        if items.isEmpty {
            Text(emptyMessage)
                .font(.nunitoSans(14))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
                .padding(.vertical, 8)
        } else {
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 12) {
                    ForEach(items) { item in
                        ProductCard(item: item, width: cardWidth)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }
            .scrollIndicators(.hidden)
        }
    }
}

/// A list row for a product: picture, name, category and price.
struct ProductRow: View {
    let item: Item
    var detail: String? = nil
    /// Shown on the right instead of the unit price, e.g. a cart line's total.
    var price: String? = nil

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // At accessibility text sizes a single row has no room, so stack picture, name and price.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        layout {
            ProductImage(item: item, cornerRadius: 8)
                .frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.nunitoSans(16).weight(.semibold))
                    .foregroundStyle(Color.primary)
                Text(detail ?? item.category)
                    .font(.nunitoSans(13))
                    // Color.secondary, not .secondary: inside a button the latter picks up the tint.
                    .foregroundStyle(Color.secondary)
            }
            if !dynamicTypeSize.isAccessibilitySize {
                Spacer(minLength: 8)
            }
            Text(price ?? item.priceText)
                .font(.raleway(16).bold())
                .foregroundStyle(Color.primary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Card and row") {
    VStack(alignment: .leading) {
        ProductScroller(items: Catalog.newItems)
        ProductRow(item: fakeItems[0]).padding()
        ProductScroller(items: [], emptyMessage: "Items you view will show here.")
    }
    .previewEnvironment()
}
