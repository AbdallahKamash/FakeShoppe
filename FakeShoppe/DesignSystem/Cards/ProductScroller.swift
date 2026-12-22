//
//  ProductScroller.swift
//  FakeShoppe
//

import SwiftUI

/// A horizontal rail of product cards. Shows `emptyMessage` when there are no items.
struct ProductScroller: View {
    /// Names the rail (see `ProductCard.sourceID`).
    let id: String
    let items: [Item]
    var cardWidth: CGFloat = 168
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var emptyMessage: String = String(localized: "Nothing here yet.")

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
                        ProductCard(item: item, style: .rail(width: cardWidth), sourceID: id)
                            // Cards settle back a little as they leave the edge.
                            .scrollTransition(.interactive, axis: .horizontal) { [reduceMotion] content, phase in
                                content.scaleEffect(phase.isIdentity || reduceMotion ? 1 : 0.93)
                            }
                    }
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.sm)
            }
            .scrollIndicators(.hidden)
        }
    }
}
