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
                    ProductImage(item: item, cornerRadius: 6)
                        .aspectRatio(1, contentMode: .fit)
                        .overlay(alignment: .topTrailing) {
                            Text("-\(discountText)")
                                .font(.raleway(13).bold())
                                // Capped so the badge doesn't cover the picture; the discount is
                                // also in the tile's VoiceOver label.
                                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                                .foregroundStyle(Color.invertedPrimary)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color.saleBadgeGradient)
                                .clipShape(UnevenRoundedRectangle(cornerRadii: RectangleCornerRadii(topLeading: 0, bottomLeading: 6, bottomTrailing: 0, topTrailing: 6)))
                        }
                        .padding(5)
                        .background(RoundedRectangle(cornerRadius: 9).fill(Color.invertedPrimary).shadow(color: Color.neutralSubtle, radius: 10))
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
