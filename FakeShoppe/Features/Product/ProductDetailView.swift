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
    /// The width the page is given (not the device's), which picks the layout.
    @State private var width: CGFloat = 0
    @State private var visibleHeight: CGFloat = .infinity

    private var quantityInCart: Int { shop.quantity(of: item.id) }
    private var isWishlisted: Bool { shop.isWishlisted(item.id) }
    private var canAddMore: Bool { quantityInCart < ShopStore.maxQuantity }

    private var description: String {
        "A \(item.name.lowercased()) from the FakeShoppe \(item.category.lowercased()) collection. "
            + "This is a demo product, so it won't ship, but it will happily sit in your cart."
    }

    var body: some View {
        ScrollView {
            Group {
                if sideBySide {
                    // Wide space (iPad, landscape iPhone): picture beside the details, so
                    // neither the picture nor the text stretches across the whole screen.
                    HStack(alignment: .top, spacing: Spacing.xl) {
                        picture
                            .frame(maxHeight: max(160, visibleHeight - 32))
                        VStack(alignment: .leading, spacing: Spacing.lg) {
                            details
                            actions
                        }
                    }
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        picture
                        details
                    }
                }
            }
            .padding()
            .frame(maxWidth: ProductDetailLayout.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        .onGeometryChange(for: CGSize.self) { proxy in
            // Width picks the layout; the height left between the bars caps the
            // picture side by side, so a square photo fits a landscape iPhone.
            CGSize(width: proxy.size.width,
                   height: proxy.size.height - proxy.safeAreaInsets.top - proxy.safeAreaInsets.bottom)
        } action: { size in
            width = size.width
            visibleHeight = size.height
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom) {
            // Side by side, the buttons sit under the details instead: a bar across a
            // landscape iPhone would leave the picture almost no height.
            if !sideBySide {
                actions
                    // Buttons keep a comfortable width on a wide screen; the bar still spans it.
                    .frame(maxWidth: ProductDetailLayout.maxButtonWidth)
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .frame(maxWidth: .infinity)
                    .background(.bar)
            }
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
        // Named for VoiceOver and the back button's history menu; shown small.
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: addCount)
        .sensoryFeedback(.selection, trigger: isWishlisted)
        .onAppear {
            shop.markViewed(item.id)
        }
    }

    private var sideBySide: Bool { ProductDetailLayout.isSideBySide(width: width) }

    private var actions: some View {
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
    }

    private var picture: some View {
        ProductImage(item: item, cornerRadius: Radius.xl)
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: 420)
            .frame(maxWidth: .infinity)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 12) {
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
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Layout choices for the product page, driven by the width it is given so iPad split
/// view, Slide Over and landscape iPhone all get a layout that fits.
nonisolated enum ProductDetailLayout {
    /// From this width the picture and details sit side by side.
    static let sideBySideMinimumWidth: CGFloat = 640
    /// Keeps lines of text a readable length on a full-width iPad.
    static let maxContentWidth: CGFloat = 960
    static let maxButtonWidth: CGFloat = 560

    static func isSideBySide(width: CGFloat) -> Bool {
        width >= sideBySideMinimumWidth
    }
}

#Preview {
    NavigationStack {
        ProductDetailView(item: Catalog.all[0])
    }
    .previewEnvironment()
}
