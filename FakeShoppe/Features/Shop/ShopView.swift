//
//  ShopView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 10/12/2025.
//

import SwiftUI

struct ShopView: View {
    @Environment(ProfileStore.self) private var profileStore
    @Environment(Router.self) private var router

    var body: some View {
        ScrollView {
            // A plain VStack: with only a few sections there's little to gain from laziness, and a
            // LazyVStack left the Top Products row empty below the tall one-column category grid.
            VStack {
                BannerSlide()
                SectionHeader(title: "Categories") {
                    SideButton(title: "See All", size: 15, destination: "All categories")
                }
                CategoriesGrid()
                SectionHeader(title: "Top Products")
                ProductScroller(items: Catalog.topProducts)
                SectionHeader(title: "New Items") {
                    SideButton(title: "See All", size: 15, destination: "All new items")
                }
                ProductScroller(items: Catalog.newItems)
                SectionHeader(title: "Flash Sale") {
                    CTimer(showIcon: true)
                }
                FlashSaleGrid()
                SectionHeader(title: "Most Popular") {
                    SideButton(title: "See All", size: 15, destination: "All popular items")
                }
                ProductScroller(items: Catalog.mostPopular)
                HStack(spacing: 5) {
                    SectionTitle(title: "Just For You")
                    Image(systemName: "star.fill").foregroundStyle(Color.brand)
                        .accessibilityHidden(true)
                    Spacer()
                }
                ProductScroller(items: Catalog.pickedForYou(favorites: profileStore.profile.favoriteCategories))
                
            }.padding(.bottom, 50)
        }
        .scrollIndicators(.hidden)
        .scrollsToTop(on: .shop)
        .navigationTitle("Shop")
        .navigationBarTitleDisplayMode(.large)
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
}

#Preview {
    NavigationStack { ShopView() }.previewEnvironment()
}
