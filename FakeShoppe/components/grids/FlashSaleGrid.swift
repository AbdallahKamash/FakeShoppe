//
//  FlashSaleGrid.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 11/12/2025.
//

import SwiftUI

/// Three-column grid of flash-sale items; each cell opens the product page.
struct FlashSaleGrid: View {
    var items: [Item] = Catalog.flashSale
    @EnvironmentObject private var router: Router

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)
    private var discountText: String {
        Catalog.flashSaleDiscount.formatted(.percent.precision(.fractionLength(0)))
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(items) { item in
                Button {
                    router.push(.product(id: item.id))
                } label: {
                    ProductImage(item: item, cornerRadius: Radius.sm)
                        .aspectRatio(1, contentMode: .fit)
                        .overlay(alignment: .topTrailing) {
                            Text("-\(discountText)")
                                .font(.footnote.weight(.semibold))
                                // Capped so the badge doesn't cover the picture; the discount is
                                // also in the tile's VoiceOver label.
                                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                                .foregroundStyle(Color.ink)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color.sticker)
                                .clipShape(UnevenRoundedRectangle(cornerRadii: RectangleCornerRadii(topLeading: 0, bottomLeading: Radius.sm, bottomTrailing: 0, topTrailing: Radius.sm)))
                        }
                        .padding(5)
                        .background(RoundedRectangle(Radius.sm).fill(Color.surface).shadow(color: Color.surfaceSunken, radius: 10))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(item.name), \(discountText) off")
                .accessibilityHint("Opens the product page")
            }
        }
        .padding(.horizontal)
    }
}

#Preview {
    FlashSaleGrid().previewEnvironment()
}
