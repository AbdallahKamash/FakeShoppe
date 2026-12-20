//
//  WishlistView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 10/12/2025.
//

import SwiftUI

struct WishlistView: View {
    @Environment(ShopStore.self) private var shop
    @EnvironmentObject private var router: Router

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                SideTitle(title: "Wishlist", size: 28)
                Spacer()
            }

            if shop.wishlistItems.isEmpty {
                ContentUnavailableView {
                    Label("No saved items yet", systemImage: "heart")
                } description: {
                    Text("Tap the heart on a product to save it here.")
                } actions: {
                    Button("Browse Products") { router.showTab(.shop) }
                        .buttonStyle(.borderedProminent)
                        .tint(Color.brandPrimary)
                }
                .frame(maxHeight: .infinity)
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
                                .tint(Color.brandPrimary)
                            }
                        }
                        .listRowBackground(Color.neutralSubtle)
                    } footer: {
                        Text("Swipe right to move an item to your cart, or left to remove it.")
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
        }
    }
}

#Preview {
    WishlistView().previewEnvironment()
}
