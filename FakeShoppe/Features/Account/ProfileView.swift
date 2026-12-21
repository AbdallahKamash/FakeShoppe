//
//  ProfileView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import SwiftUI

struct ProfileView: View {
    @Environment(ProfileStore.self) private var profileStore
    @Environment(ShopStore.self) private var shop
    var body: some View {
        ScrollView {
            VStack {
                // Its buttons stay in the page for now: 6.8 moves Settings to a pushed
                // screen, and the bar's controls move to the toolbar with it.
                TopBar()
                AnnouncementBanner()
                SectionHeader(title: "Recently Viewed")
                ProductScroller(items: shop.recentlyViewedItems, emptyMessage: "Items you view will show here.")
                SectionHeader(title: "My Orders")
                MyOrdersButtons()
            }
        }
        .scrollsToTop(on: .profile)
        .navigationTitle("Hello, " + firstName(profileStore.profile.name))
        .navigationBarTitleDisplayMode(.large)
    }
}

#Preview {
    CTimer()
}
