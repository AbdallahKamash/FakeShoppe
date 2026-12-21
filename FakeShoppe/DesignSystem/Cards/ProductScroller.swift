//
//  ProductScroller.swift
//  FakeShoppe
//

import SwiftUI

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
