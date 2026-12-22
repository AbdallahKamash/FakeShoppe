//
//  FlashSaleSection.swift
//  FakeShoppe
//

import SwiftUI

/// The flash sale: a cobalt block with a big running clock, and the products hanging over
/// its lower edge like goods over a counter.
struct FlashSaleSection: View {
    /// How far the cobalt reaches down behind the photos.
    private static let overlap: CGFloat = 116

    let items: [Item]
    @Environment(Router.self) private var router

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.md) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        title
                        Spacer()
                        seeAll
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        title
                        seeAll
                    }
                }
                FlashSaleCountdown()
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.xl)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: Radius.band, topTrailingRadius: Radius.band)
                    .fill(Color.brandBand)
                    .ignoresSafeArea(.container, edges: .horizontal)
            }

            ProductScroller(id: "flash-sale", items: items)
                .background(alignment: .top) {
                    UnevenRoundedRectangle(bottomLeadingRadius: Radius.band, bottomTrailingRadius: Radius.band)
                        .fill(Color.brandBand)
                        .frame(height: Self.overlap)
                        // Meets the block above without a hairline between them.
                        .padding(.top, -1)
                        .ignoresSafeArea(.container, edges: .horizontal)
                }
        }
    }

    private var title: some View {
        Text("Flash Sale")
            .font(.display)
            .tracking(-1)
            .foregroundStyle(Color.onBrand)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .accessibilityAddTraits(.isHeader)
    }

    private var seeAll: some View {
        Button("See all") { router.push(.products(.flashSale)) }
            .font(.subheadline.weight(.semibold))
            .buttonStyle(.link(.onBrand))
            .accessibilityLabel("See all, Flash Sale")
    }
}
