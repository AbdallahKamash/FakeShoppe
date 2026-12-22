//
//  WishlistHeart.swift
//  FakeShoppe
//

import SwiftUI

/// The heart on a product card: toggles the item in the wishlist.
struct WishlistHeart: View {
    let item: Item
    @Environment(ShopStore.self) private var shop
    /// Bounces for a tap, not when a sync changes the wishlist.
    @State private var taps = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let isSaved = shop.isWishlisted(item.id)
        Button(isSaved ? "Remove \(item.name) from Wishlist" : "Add \(item.name) to Wishlist",
               systemImage: isSaved ? "heart.fill" : "heart") {
            taps += 1
            withMotion(.quick) { shop.toggleWishlist(item.id) }
        }
        .labelStyle(.iconOnly)
        .contentTransition(.symbolEffect(.replace))
        .symbolEffect(.bounce, options: reduceMotion ? .speed(100) : .default, value: taps)
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(isSaved ? Color.brand : Color.textPrimary)
        .frame(width: 32, height: 32)
        .background(Color.surface.opacity(0.9), in: Circle())
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
        .padding(Spacing.xxs)
        .sensoryFeedback(.selection, trigger: taps)
    }
}
