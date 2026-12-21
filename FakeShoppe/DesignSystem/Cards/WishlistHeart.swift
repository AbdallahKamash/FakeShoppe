//
//  WishlistHeart.swift
//  FakeShoppe
//

import SwiftUI

/// The heart on a product card: toggles the item in the wishlist.
struct WishlistHeart: View {
    let item: Item
    @Environment(ShopStore.self) private var shop

    var body: some View {
        let isSaved = shop.isWishlisted(item.id)
        Button(isSaved ? "Remove \(item.name) from Wishlist" : "Add \(item.name) to Wishlist",
               systemImage: isSaved ? "heart.fill" : "heart") {
            withMotion(.quick) { shop.toggleWishlist(item.id) }
        }
        .labelStyle(.iconOnly)
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(isSaved ? Color.brand : Color.textPrimary)
        .frame(width: 32, height: 32)
        .background(Color.surface.opacity(0.9), in: Circle())
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
        .padding(Spacing.xxs)
        .sensoryFeedback(.selection, trigger: isSaved)
    }
}
