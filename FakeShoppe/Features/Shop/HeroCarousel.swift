//
//  HeroCarousel.swift
//  FakeShoppe
//

import SwiftUI

/// The collections, one card at a time, with native swiping. It moves on by itself every
/// 6 seconds, but never while touched, and not at all with Reduce Motion or VoiceOver on.
struct HeroCarousel: View {
    static let height: CGFloat = 420

    let collections: [ShopCollection]
    let open: (ShopCollection) -> Void

    @State private var currentID: String?
    @State private var isTouched = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.scenePhase) private var scenePhase

    private var index: Int { collections.firstIndex { $0.slug == currentID } ?? 0 }

    /// Restarts the timer when any of these change.
    private struct Advance: Equatable {
        let index: Int
        let isAllowed: Bool
    }

    private var canAdvance: Bool {
        !isTouched && !reduceMotion && !voiceOver && scenePhase == .active && collections.count > 1
    }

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
            .onScrollPhaseChange { _, phase in
                isTouched = phase == .tracking || phase == .interacting || phase == .decelerating
            }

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
        .task(id: Advance(index: index, isAllowed: canAdvance)) {
            guard canAdvance else { return }
            try? await Task.sleep(for: .seconds(6))
            guard !Task.isCancelled else { return }
            withMotion(.standard) { currentID = collections[(index + 1) % collections.count].slug }
        }
    }

    private func card(_ collection: ShopCollection, position: Int) -> some View {
        PromoCard(headline: collection.title, message: collection.subtitle,
                  sticker: position == 0 ? "Just landed" : nil,
                  imageURL: cover(of: collection)?.imageUrl,
                  fallbackSymbol: cover(of: collection)?.symbolName ?? "tshirt",
                  minHeight: Self.height, actionTitle: "Shop the edit") { open(collection) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Collection \(position + 1) of \(collections.count): \(collection.title). \(collection.subtitle)")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { open(collection) }
    }

    /// The first product with a photo of its own, so the picture belongs to the collection.
    private func cover(of collection: ShopCollection) -> Item? {
        let items = collection.productIDs.compactMap(Catalog.item(id:))
        return items.first { Catalog.details(of: $0.id).imageAlt != nil } ?? items.first
    }
}
