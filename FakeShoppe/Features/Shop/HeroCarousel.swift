//
//  HeroCarousel.swift
//  FakeShoppe
//

import SwiftUI

/// The collections, one card at a time, with native swiping. It never moves by itself:
/// moving content needs a way to stop it (WCAG 2.2.2), and the next card already peeks in.
struct HeroCarousel: View {
    /// Shorter on an iPhone on its side, so the title and the button are on the screen.
    static func height(in sizeClass: UserInterfaceSizeClass?) -> CGFloat { sizeClass == .compact ? 220 : 420 }

    let collections: [ShopCollection]
    let open: (ShopCollection) -> Void

    @State private var currentID: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var index: Int { collections.firstIndex { $0.slug == currentID } ?? 0 }

    var body: some View {
        VStack(spacing: Spacing.sm) {
            ScrollView(.horizontal) {
                LazyHStack(spacing: Spacing.md) {
                    ForEach(Array(collections.enumerated()), id: \.element.slug) { position, collection in
                        card(collection, position: position)
                            .containerRelativeFrame(.horizontal) { width, _ in min(width, 640) }
                            .scrollTransition(.interactive) { [reduceMotion] content, phase in
                                content.scaleEffect(phase.isIdentity || reduceMotion ? 1 : 0.92)
                            }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $currentID)
            .contentMargins(.horizontal, Spacing.lg, for: .scrollContent)
            .scrollIndicators(.hidden)
            .scrollClipDisabled()

            HStack(spacing: Spacing.xs + 2) {
                ForEach(collections.indices, id: \.self) { dot in
                    Capsule()
                        .fill(Color.onBrand.opacity(dot == index ? 1 : 0.4))
                        .frame(width: dot == index ? 22 : 8, height: 8)
                }
            }
            .animation(Motion.standard, value: index)
            // Each card already says which one of how many it is.
            .accessibilityHidden(true)
        }
    }

    private func card(_ collection: ShopCollection, position: Int) -> some View {
        PromoCard(headline: collection.title.localizedTerm, message: collection.subtitle.localizedTerm,
                  sticker: position == 0 ? String(localized: "Just landed") : nil,
                  imageURL: cover(of: collection)?.imageUrl,
                  fallbackSymbol: cover(of: collection)?.symbolName ?? "tshirt",
                  minHeight: Self.height(in: verticalSizeClass), actionTitle: String(localized: "Shop the edit")) { open(collection) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Collection \(position + 1) of \(collections.count): \(collection.title.localizedTerm). \(collection.subtitle.localizedTerm)")
            .accessibilityInputLabels([String(localized: "Shop the edit"), collection.title.localizedTerm])
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { open(collection) }
    }

    /// The first product with a photo of its own, so the picture belongs to the collection.
    private func cover(of collection: ShopCollection) -> Item? {
        let items = collection.productIDs.compactMap(Catalog.item(id:))
        return items.first { Catalog.details(of: $0.id).imageAlt != nil } ?? items.first
    }
}
