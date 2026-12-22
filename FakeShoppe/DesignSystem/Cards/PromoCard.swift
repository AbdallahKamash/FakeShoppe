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
    var message: String? = nil
    var sticker: String? = String(localized: "New in")
    var imageURL: URL? = nil
    var fallbackSymbol = "tshirt"
    /// The card grows past this when large text needs more room.
    var minHeight: CGFloat = 340
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    let actionTitle: String
    let action: () -> Void

    /// On an iPhone on its side the button sits beside the text, so the tab bar doesn't cover it.
    private var isLow: Bool { verticalSizeClass == .compact && !dynamicTypeSize.isAccessibilitySize }
    private var layout: AnyLayout {
        isLow ? AnyLayout(HStackLayout(alignment: .bottom, spacing: Spacing.md))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.md))
    }

    var body: some View {
        Button(action: action) { card }
            .buttonStyle(.card)
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
                if let sticker { Sticker(text: sticker) }
                Spacer(minLength: isLow ? 0 : Spacing.xxl)
                layout {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(headline)
                        .font(.display)
                        .tracking(-1)
                        .minimumScaleFactor(0.6)
                    if let message, !message.isEmpty {
                        Text(message)
                            .font(.body)
                    }
                }
                .foregroundStyle(Color.onBrand)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: isLow ? .infinity : nil, alignment: .leading)
                // Looks like the button, but the whole card is one: a photo this big gets tapped.
                Text(actionTitle)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, dynamicTypeSize.isAccessibilitySize ? Spacing.xl : Spacing.lg)
                    .padding(.vertical, Spacing.sm)
                    .frame(minHeight: 44)
                    .background(Color.onBrand, in: Capsule())
                }
        }
        .padding(Spacing.lg)
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .bottomLeading)
        .background {
            RemoteImage(url: imageURL, fallbackSymbol: fallbackSymbol, maxPixels: nil)
                // Wider than the card and sliding slower than it, so the photo has depth.
                .visualEffect { [reduceMotion] content, proxy in
                    let x = proxy.frame(in: .scrollView(axis: .horizontal)).minX
                    return content
                        .scaleEffect(reduceMotion ? 1 : 1.16)
                        .offset(x: reduceMotion ? 0 : max(-1, min(1, x / max(proxy.size.width, 1))) * -proxy.size.width * 0.08)
                }
                .overlay {
                    // A scrim so white text stays readable on any photo. Large text reaches the
                    // top of the card, so it needs the dark all the way up.
                    let isEven = dynamicTypeSize.isAccessibilitySize || contrast == .increased
                    LinearGradient(colors: isEven ? [.black.opacity(0.6), .black.opacity(0.8)]
                                       : [.black.opacity(0), .black.opacity(0.3), .black.opacity(0.8)],
                                   startPoint: .top, endPoint: .bottom)
                }
        }
        .clipShape(RoundedRectangle(Radius.xl))
        .contentShape(RoundedRectangle(Radius.xl))
    }
}

#Preview {
    PromoCard(headline: "Layers for cold mornings", actionTitle: "Shop the edit") {}
        .padding()
        .background(Color.brandBand)
}
