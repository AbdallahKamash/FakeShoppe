//
//  StartView.swift
//  FakeShoppe
//

import SwiftUI

/// The first screen for someone signed out (step 5.12): a cobalt store front with
/// this week's new products, one main action and a way back in for existing
/// accounts. The credit line lives in Settings → About.
struct StartView: View {
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    @State private var viewportHeight: CGFloat = 0

    /// Four new products, from different categories where there are enough, so the
    /// collage shows the range.
    private static let featured: [Item] = {
        var seen = Set<String>()
        let varied = Catalog.newItems.filter { seen.insert($0.category).inserted }
        let rest = (Catalog.newItems + Catalog.all).filter { item in !varied.contains(item) }
        var picked: [Item] = []
        for item in varied + rest where !picked.contains(item) && picked.count < 4 { picked.append(item) }
        return picked
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                collage
                    .containerRelativeFrame(.vertical) { height, _ in height * 0.5 }
                    .padding(.horizontal, Spacing.lg)
                    .padding(.top, Spacing.sm)

                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text("FakeShoppe")
                        .font(.custom("Bricolage Grotesque", size: 52, relativeTo: .largeTitle).weight(.heavy))
                        .tracking(-1.5)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .accessibilityAddTraits(.isHeader)
                    Text("New in every week. Your bag, on every device.")
                        .font(.title3)
                        .foregroundStyle(Color.onBrandSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(Color.onBrand)
                .padding(.horizontal, Spacing.lg)
                .padding(.top, Spacing.xl)

                Spacer(minLength: Spacing.xxl)

                VStack(spacing: Spacing.xs) {
                    Button("Create account") { router.push(.createAccount) }
                        .buttonStyle(.onBand)
                    Button("I have an account") { router.push(.signIn) }
                        .buttonStyle(.onBandText)
                    // An account is only needed to check out; the guest's bag then moves into it.
                    Button("Browse as a guest") { router.replaceWith(.homepage) }
                        .buttonStyle(.onBandText)
                }
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Spacing.lg)
                .padding(.bottom, Spacing.lg)
            }
            // At least a screen tall, so the buttons sit at the bottom; taller at
            // large text sizes, where the page scrolls instead of cutting them off.
            .frame(minHeight: viewportHeight)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { viewportHeight = $0 }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.brandBand.ignoresSafeArea())
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onAppear { appeared = true }
    }

    /// Two staggered columns of product tiles with the "New in" sticker on top.
    private var collage: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            VStack(spacing: Spacing.md) {
                tile(0, heightShare: 0.6)
                tile(2, heightShare: 0.4)
            }
            VStack(spacing: Spacing.md) {
                tile(1, heightShare: 0.42)
                tile(3, heightShare: 0.58)
            }
            .padding(.top, Spacing.xxl)
        }
        .overlay {
            Sticker(text: String(localized: "New in"))
                .scaleEffect(1.6)
                .rotationEffect(.degrees(-8))
                .offset(x: 6, y: 18)
                .scaleEffect(appeared || reduceMotion ? 1 : 0.4)
                .opacity(appeared ? 1 : 0)
                .animation(reduceMotion ? nil : Motion.emphasized.animation.delay(0.25), value: appeared)
                .accessibilityHidden(true)
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func tile(_ index: Int, heightShare: CGFloat) -> some View {
        if Self.featured.indices.contains(index) {
            ProductImage(item: Self.featured[index], cornerRadius: Radius.xl)
                .containerRelativeFrame(.vertical) { height, _ in max(0, height * 0.5 * heightShare - Spacing.md) }
                .frame(maxWidth: .infinity)
                .offset(y: appeared || reduceMotion ? 0 : 24)
                .opacity(appeared ? 1 : 0)
                .animation(reduceMotion ? nil : Motion.standard.animation.delay(Double(index) * 0.06), value: appeared)
        }
    }
}

#Preview {
    NavigationStack { StartView() }.previewEnvironment()
}
