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
                TopBar()
                HStack {
                    SideTitle(title: "Hello, " + firstName(profileStore.profile.name), size: 28)
                    Spacer()
                }
                AnnouncementBanner()
                HStack {
                    SideTitle(title: "Recently Viewed", size: 21)
                    Spacer()
                }
                ProductScroller(items: shop.recentlyViewedItems, emptyMessage: "Items you view will show here.")
                HStack {
                    SideTitle(title: "My Orders", size: 21)
                    Spacer()
                }
                MyOrdersButtons()
            }
        }
        .scrollsToTop(on: .profile)
    }
}

#Preview {
    CTimer()
}
