//
//  ProductRow.swift
//  FakeShoppe
//

import SwiftUI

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
                Text(detail ?? item.category.localizedTerm)
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            }
            // Wrap instead of cutting the name or size off.
            .fixedSize(horizontal: false, vertical: true)
            if !dynamicTypeSize.isAccessibilitySize {
                Spacer(minLength: Spacing.sm)
            }
            if let price {
                Text(price)
                    .font(.price.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .layoutPriority(1)
            } else {
                PriceView(item: item, showsDiscount: false)
            }
        }
        .padding(.vertical, Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}
