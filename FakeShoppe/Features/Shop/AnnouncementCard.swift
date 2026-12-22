//
//  AnnouncementCard.swift
//  FakeShoppe
//

import SwiftUI

/// A message from the shop (free shipping, a promo code), from `announcements`: a yellow
/// coupon, with its action on the stub.
struct AnnouncementCard: View {
    let announcement: Announcement
    @Environment(Router.self) private var router
    @Environment(ShopStore.self) private var shop
    @State private var stubHeight: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(announcement.title.localizedTerm).font(.hero)
                Text(announcement.message.localizedTerm).font(.subheadline)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(Spacing.lg)
            if let link = announcement.link.flatMap(DeepLink.init(url:)), !link.isEmailLink {
                Button {
                    router.open(link) { shop.catalog.contains($0) }
                } label: {
                    HStack {
                        Text(announcement.actionTitle.localizedTerm)
                        Spacer()
                        Image(systemName: "arrow.forward").accessibilityHidden(true)
                    }
                    .font(.body.weight(.semibold))
                    .padding(.horizontal, Spacing.lg)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.card)
                .overlay(alignment: .top) {
                    Line().stroke(style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                        .frame(height: 1.5)
                        .opacity(0.5)
                        .padding(.horizontal, Spacing.lg)
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { stubHeight = $0 }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(Color.ink)
        .background {
            if stubHeight > 0 {
                Ticket(notchY: stubHeight).fill(Color.sticker)
            } else {
                RoundedRectangle(Radius.xl).fill(Color.sticker)
            }
        }
    }
}

/// The tear line.
private struct Line: Shape {
    nonisolated func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}
