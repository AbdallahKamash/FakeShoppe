//
//  FlashSaleGrid.swift
//  FakeShoppe
//

import SwiftUI

/// The flash-sale items as a two-column grid of product cards (one column at
/// accessibility text sizes). Each card shows the sale price and the percent off.
struct FlashSaleGrid: View {
    var items: [Item] = Catalog.flashSale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Spacing.md, alignment: .top),
              count: dynamicTypeSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: Spacing.lg) {
            ForEach(items) { item in
                ProductCard(item: item, style: .grid)
            }
        }
        .padding(.horizontal, Spacing.lg)
    }
}

#Preview {
    ScrollView { FlashSaleGrid() }.previewEnvironment()
}
