//
//  ShopView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 10/12/2025.
//

import SwiftUI
import Combine

struct ShopView: View {
    @Environment(ProfileStore.self) private var profileStore

    var body: some View {
        ScrollView {
            // A plain VStack: with only a few sections there's little to gain from laziness, and a
            // LazyVStack left the Top Products row empty below the tall one-column category grid.
            VStack {
                HStack {
                    SideTitle(title: "Shop", size: 28)
                    SearchField()
                }
                BannerSlide()
                SectionHeader(title: "Categories") {
                    SideButton(title: "See All", size: 15, destination: "All categories")
                }
                CategoriesGrid()
                HStack {
                    SideTitle(title: "Top Products", size: 21)
                    Spacer()
                }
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
                    SideTitle(title: "Just For You", size: 21)
                    Image(systemName: "star.fill").foregroundStyle(Color.brand)
                        .accessibilityHidden(true)
                    Spacer()
                }
                ProductScroller(items: Catalog.pickedForYou(favorites: profileStore.profile.favoriteCategories))
                
            }.padding(.bottom, 50)
        }
        .scrollIndicators(.hidden)
        .scrollsToTop(on: .shop)
    }
}

#Preview {
    ShopView().previewEnvironment()
}
