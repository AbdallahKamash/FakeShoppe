//
//  FlashSaleGrid.swift
//  FakeShoppe
//

import SwiftUI

/// The flash-sale items as a grid of product cards: two columns on a phone, more as
/// the width grows (see `AdaptiveGrid`). Each card shows the sale price and the percent off.
struct FlashSaleGrid: View {
    var items: [Item] = Catalog.flashSale

    var body: some View {
        AdaptiveGrid {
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
