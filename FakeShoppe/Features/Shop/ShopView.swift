//
//  ShopView.swift
//  FakeShoppe
//

import SwiftUI

/// The Shop: the newest collections in the cobalt band, then rails to browse
/// (docs/redesign/direction.md → FIRST VIEWPORT).
struct ShopView: View {
    @Environment(ShopServices.self) private var services
    @Environment(ProfileStore.self) private var profileStore
    @Environment(ShopStore.self) private var shop
    @Environment(Router.self) private var router
    @Environment(\.flashSale) private var flashSale
    @State private var model = ShopHomeModel()
    /// Whether the band is still behind the navigation bar.
    @State private var isAtTop = true

    private var pickedForYou: [Item] {
        Catalog.pickedForYou(favorites: profileStore.profile.favoriteCategories,
                             saved: shop.wishlistItems.map(\.category),
                             viewed: shop.recentlyViewedItems.map(\.category))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                band

                SectionHeader(title: "Categories") {}
                CategoryRail()

                rail("new-in")

                if flashSale.isRunning {
                    SectionHeader(title: "Flash Sale") {
                        HStack(spacing: Spacing.md) {
                            FlashSaleCountdown()
                            SeeAllButton(title: "Flash Sale") { router.push(.products(.flashSale)) }
                        }
                    }
                    ProductScroller(id: "flash-sale", items: Catalog.all.filter { flashSale.productIDs.contains($0.id) })
                }

                if let announcement = model.announcements.value?.first {
                    AnnouncementCard(announcement: announcement)
                        .padding(.horizontal, Spacing.lg)
                        .padding(.top, Spacing.lg)
                }

                rail("trending")

                SectionHeader(title: "Picked for You")
                ProductScroller(id: "picked", items: pickedForYou)

                rail("most-popular")

                if let announcement = model.announcements.value?.dropFirst().first {
                    AnnouncementCard(announcement: announcement)
                        .padding(.horizontal, Spacing.lg)
                        .padding(.top, Spacing.lg)
                }

                if !shop.recentlyViewedItems.isEmpty {
                    SectionHeader(title: "Recently Viewed") {
                        Button("Clear") { withMotion(.standard) { shop.clearRecentlyViewed() } }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.brand)
                            .frame(minWidth: 44, minHeight: 44)
                            .padding(.trailing, Spacing.lg)
                            .accessibilityLabel("Clear recently viewed")
                    }
                    ProductScroller(id: "recent", items: shop.recentlyViewedItems)
                }
            }
            .padding(.bottom, Spacing.xxl)
        }
        .scrollIndicators(.hidden)
        .background(Color.ground)
        .scrollsToTop(on: .shop)
        .refreshable { await model.refresh(from: services) }
        .task { await model.load(from: services) }
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top < 40
        } action: { _, atTop in
            withMotion(.quick) { isAtTop = atTop }
        }
        .navigationTitle(isAtTop ? "" : "Shop")
        .navigationBarTitleDisplayMode(.inline)
        // Over the cobalt band the status bar has to be light in both appearances.
        .toolbarColorScheme(isAtTop ? .dark : nil, for: .navigationBar)
        .toolbar {
            // Search has its own tab; this opens it on its first screen rather than
            // keeping a second search field here.
            ToolbarItem(placement: .topBarTrailing) {
                Button("Search products", systemImage: "magnifyingglass") {
                    router.showTab(.search)
                }
            }
        }
    }

    /// The cobalt band: the title and the collection carousel. It runs up behind the
    /// status bar, and past it when the page is pulled down.
    private var band: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Shop")
                .font(.screenTitle)
                .foregroundStyle(Color.onBrand)
                .padding(.horizontal, Spacing.lg)
                .accessibilityAddTraits(.isHeader)
            if let collections = model.collections.value {
                HeroCarousel(collections: collections) { collection in
                    router.push(.products(.collection(slug: collection.slug, title: collection.title)))
                }
            } else {
                RoundedRectangle(Radius.xl)
                    .fill(Color.onBrand.opacity(0.12))
                    .frame(height: HeroCarousel.height)
                    .padding(.horizontal, Spacing.lg)
                    .accessibilityLabel("Loading collections")
            }
        }
        .padding(.bottom, Spacing.lg)
        .background {
            UnevenRoundedRectangle(bottomLeadingRadius: Radius.band, bottomTrailingRadius: Radius.band, style: .continuous)
                .fill(Color.brandBand)
                .padding(.top, -1000)
        }
    }

    @ViewBuilder
    private func rail(_ slug: String) -> some View {
        if let collection = model.collection(slug) {
            SectionHeader(title: collection.title) {
                SeeAllButton(title: collection.title) {
                    router.push(.products(.collection(slug: slug, title: collection.title)))
                }
            }
            ProductScroller(id: slug, items: collection.productIDs.compactMap { shop.catalog.item(id: $0) })
        } else if model.collections.isLoading {
            LoadingStateView(shape: .rail)
        }
    }
}

#Preview("Loaded") {
    NavigationStack { ShopView() }.previewEnvironment()
}

#Preview("Offline, nothing saved") {
    let catalog = BundledCatalogService()
    catalog.failing = [.collections, .announcements]
    return NavigationStack { ShopView() }.previewEnvironment(AppEnvironment.inMemory(catalog: catalog))
}
