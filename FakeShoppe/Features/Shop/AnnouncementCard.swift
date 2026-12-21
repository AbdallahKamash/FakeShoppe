//
//  AnnouncementCard.swift
//  FakeShoppe
//

import SwiftUI

/// A message from the shop (free shipping, a promo code), from `announcements`.
struct AnnouncementCard: View {
    let announcement: Announcement
    @Environment(Router.self) private var router
    @Environment(ShopStore.self) private var shop

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(announcement.title)
                .font(.section)
                .foregroundStyle(Color.textPrimary)
            Text(announcement.message)
                .font(.subheadline)
                .foregroundStyle(Color.textSecondary)
            if let link = announcement.link.flatMap(DeepLink.init(url:)), !link.isEmailLink {
                Button(announcement.actionTitle) {
                    router.open(link) { shop.catalog.contains($0) }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.brand)
                .frame(minHeight: 44)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.lg)
        .background(Color.brandSoft, in: RoundedRectangle(Radius.lg))
    }
}
