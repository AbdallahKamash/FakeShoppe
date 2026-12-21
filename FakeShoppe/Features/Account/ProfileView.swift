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
    @Environment(Router.self) private var router
    @Environment(\.toast) private var toast

    var body: some View {
        ScrollView {
            VStack {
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
        .toolbar {
            // The photo is the account's way into Settings, as in the App Store.
            ToolbarItem(placement: .topBarLeading) {
                PFP(size: 32) { router.push(.settings) }
            }
            // A photo reads better without the glass capsule behind toolbar buttons.
            .sharedBackgroundVisibility(.hidden)

            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    toast.comingSoon("Scan barcode")
                } label: {
                    Label("Scan barcode", systemImage: "barcode.viewfinder")
                }

                // The screens behind these don't exist yet; a menu keeps them out of the
                // bar until they do, instead of a row of buttons that only say "coming soon".
                Menu {
                    Button("My Activity", systemImage: "clock.arrow.circlepath") {
                        toast.comingSoon("My Activity")
                    }
                } label: {
                    Label("Menu", systemImage: "line.3.horizontal")
                }

                Button {
                    router.push(.settings)
                } label: {
                    Label("Settings", systemImage: "gear")
                }
            }
        }
    }
}

#Preview {
    CTimer()
}
