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
        .buttonStyle(PhotoButtonStyle(color: isSaved ? .brand : .textPrimary))
        .contentTransition(.symbolEffect(.replace))
        .symbolEffect(.bounce, options: reduceMotion ? .speed(100) : .default, value: taps)
        .font(.subheadline.weight(.semibold))
        .padding(Spacing.xxs)
        .sensoryFeedback(.selection, trigger: taps)
    }
}
