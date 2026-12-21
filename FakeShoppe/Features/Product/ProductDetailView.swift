//
//  ProductDetailView.swift
//  FakeShoppe
//

import SwiftUI

/// A product page: picture, details, Share, wishlist toggle and Add to Cart.
/// Pushed on the app's NavigationStack, so it has the system back button and edge swipe.
struct ProductDetailView: View {
    @Environment(\.toast) private var toast
    let item: Item

    @Environment(ShopStore.self) private var shop
    @Environment(Router.self) private var router
    /// Bumped on each add, to trigger the success haptic.
    @State private var addCount = 0

    private var quantityInCart: Int { shop.quantity(of: item.id) }
    private var isWishlisted: Bool { shop.isWishlisted(item.id) }
    private var canAddMore: Bool { quantityInCart < ShopStore.maxQuantity }

    private var description: String {
        "A \(item.name.lowercased()) from the FakeShoppe \(item.category.lowercased()) collection. "
            + "This is a demo product, so it won't ship, but it will happily sit in your cart."
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ProductImage(item: item, cornerRadius: Radius.xl)
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: 420)
                    .frame(maxWidth: .infinity)

                Text(item.category.uppercased())
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.brand)
                    .padding(.top, 8)

                Text(item.name)
                    .font(.hero)

                PriceView(item: item, font: .title3)

                Text(description)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if quantityInCart > 0 {
                    Label("\(quantityInCart) in your cart", systemImage: "cart.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.brand)
                        .padding(.top, 4)
                }
            }
            .padding()
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 4) {
                Button(canAddMore ? "Add to Cart" : "Maximum in Cart") {
                    shop.addToCart(item.id)
                    addCount += 1
                    toast("Added \(item.name) to your cart.", type: .success)
                }
                .buttonStyle(.primary)
                .disabled(!canAddMore)

                if quantityInCart > 0 {
                    Button("Go to Cart") {
                        router.showTab(.cart)
                    }
                    .buttonStyle(.secondary)
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)
            .background(.bar)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ProductShareLink(item: item)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    shop.toggleWishlist(item.id)
                } label: {
                    Image(systemName: isWishlisted ? "heart.fill" : "heart")
                        .foregroundStyle(isWishlisted ? Color.danger : Color.primary)
                        .contentTransition(.symbolEffect(.replace))
                }
                .accessibilityLabel(isWishlisted ? "Remove from wishlist" : "Add to wishlist")
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: addCount)
        .sensoryFeedback(.selection, trigger: isWishlisted)
        .onAppear {
            shop.markViewed(item.id)
        }
    }
}

#Preview {
    NavigationStack {
        ProductDetailView(item: Catalog.all[0])
    }
    .previewEnvironment()
}
