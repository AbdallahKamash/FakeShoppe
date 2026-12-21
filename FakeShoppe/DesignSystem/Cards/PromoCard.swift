//
//  PromoCard.swift
//  FakeShoppe
//

import SwiftUI

/// The collection hero that sits in the cobalt brand band (see DESIGN.md and
/// docs/redesign/direction.md → FIRST VIEWPORT): photo, a yellow sticker, the
/// headline and a white button.
struct PromoCard: View {
    let headline: String
    var sticker: String? = "New in"
    var imageURL: URL? = nil
    var fallbackSymbol = "tshirt"
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RemoteImage(url: imageURL, fallbackSymbol: fallbackSymbol)
                .aspectRatio(4 / 5, contentMode: .fit)
                .frame(maxWidth: .infinity)
                .overlay {
                    // A scrim so white text stays readable on any photo.
                    LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
                }

            VStack(alignment: .leading, spacing: Spacing.md) {
                Text(headline)
                    .font(.hero)
                    .foregroundStyle(Color.onBrand)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Button(actionTitle, action: action)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, Spacing.lg)
                    .frame(minHeight: 44)
                    .background(Color.onBrand, in: Capsule())
                    .buttonStyle(.plain)
            }
            .padding(Spacing.lg)
        }
        .overlay(alignment: .topLeading) {
            if let sticker {
                Sticker(text: sticker)
                    .padding(Spacing.lg)
            }
        }
        .clipShape(RoundedRectangle(Radius.xl))
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    PromoCard(headline: "Layers for cold mornings", actionTitle: "Shop the edit") {}
        .padding()
        .background(Color.brandBand)
}
