//
//  WishlistView.swift
//  FakeShoppe
//

import SwiftUI

struct WishlistView: View {
    enum Order: String, CaseIterable, Identifiable {
        case recent = "Recently Added"
        case priceUp = "Price: Low to High"
        case priceDown = "Price: High to Low"
        var id: Self { self }
    }

    @Environment(ShopStore.self) private var shop
    @Environment(Router.self) private var router
    @Environment(\.flashSale) private var flashSale
    @AppStorage("wishlistOrder") private var order = Order.recent

    private var items: [Item] {
        let items = shop.wishlistItems
        switch order {
        case .recent: return items
        case .priceUp: return items.sorted { flashSale.currentPriceCents(for: $0) < flashSale.currentPriceCents(for: $1) }
        case .priceDown: return items.sorted { flashSale.currentPriceCents(for: $0) > flashSale.currentPriceCents(for: $1) }
        }
    }

    /// The list as a message: a name, price and link per line.
    static func shareText(_ items: [Item], sale: FlashSale) -> String {
        ([String(localized: "My FakeShoppe wishlist")] + items.map {
            "\($0.name), \(Money.text(sale.currentPriceCents(for: $0))): \(ProductLink.url(for: $0)?.absoluteString ?? "")"
        }).joined(separator: "\n")
    }

    var body: some View {
        Group {
            if shop.wishlistItems.isEmpty {
                EmptyStateView(
                    title: String(localized: "No saved items yet"),
                    systemImage: "heart",
                    message: String(localized: "Tap the heart on a product to save it here."),
                    actionTitle: String(localized: "Browse Products")
                ) { router.showTab(.shop) }
            } else {
                ScrollView {
                    AdaptiveGrid {
                        ForEach(items) { item in
                            VStack(spacing: Spacing.sm) {
                                ProductCard(item: item, style: .grid, sourceID: "wishlist", showsQuickAdd: false)
                                if let drop = shop.priceDropCents(for: item) {
                                    Label("Down \(Money.text(drop))", systemImage: "arrow.down.circle.fill")
                                        .modifier(WordsFirst())
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(Color.success)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                // A badge or price drop makes a card taller; the buttons of a row still line up.
                                Spacer(minLength: 0)
                                MoveToBagButton(item: item) { Text("Move to Bag") }
                                    .buttonStyle(.secondary)
                            }
                            .frame(maxHeight: .infinity)
                        }
                    }
                    .padding(Spacing.lg)
                    .id(ScrollTop.id)
                }
                .scrollsToTop(on: .wishlist)
                .toolbar {
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        ShareLink(item: Self.shareText(items, sale: flashSale), subject: Text("My FakeShoppe wishlist"))
                        Menu("Sort", systemImage: "arrow.up.arrow.down") {
                            Picker("Sort", selection: $order) {
                                ForEach(Order.allCases) { Text($0.rawValue.localizedTerm).tag($0) }
                            }
                        }
                    }
                }
            }
        }
        .background(Color.ground)
        .navigationTitle("Wishlist")
        .navigationBarTitleDisplayMode(.large)
    }
}

#Preview {
    NavigationStack { WishlistView() }.previewEnvironment()
}
