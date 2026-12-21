//
//  WishlistView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 10/12/2025.
//

import SwiftUI

struct WishlistView: View {
    @Environment(ShopStore.self) private var shop
    @Environment(Router.self) private var router

    var body: some View {
        // A Group rather than a VStack, so the List is the screen's root scroll view
        // and the large title collapses as it scrolls.
        Group {
            if shop.wishlistItems.isEmpty {
                EmptyStateView(
                    title: "No saved items yet",
                    systemImage: "heart",
                    message: "Tap the heart on a product to save it here.",
                    actionTitle: "Browse Products"
                ) { router.showTab(.shop) }
            } else {
                List {
                    Section {
                        ForEach(shop.wishlistItems) { item in
                            Button {
                                router.push(.product(id: item.id))
                            } label: {
                                ProductRow(item: item)
                            }
                            .swipeActions(edge: .trailing) {
                                Button("Remove", systemImage: "heart.slash", role: .destructive) {
                                    shop.removeFromWishlist(item.id)
                                }
                            }
                            .swipeActions(edge: .leading) {
                                Button("Move to Cart", systemImage: "cart.badge.plus") {
                                    shop.moveToCart(item.id)
                                }
                                .tint(Color.brand)
                            }
                        }
                        .listRowBackground(Color.surfaceSunken)
                    } footer: {
                        Text("Swipe right to move an item to your cart, or left to remove it.")
                    }
                    .id(ScrollTop.id)
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .scrollsToTop(on: .wishlist)
            }
        }
        .navigationTitle("Wishlist")
        .navigationBarTitleDisplayMode(.large)
    }
}

#Preview {
    NavigationStack { WishlistView() }.previewEnvironment()
}
