//
//  CartView.swift
//  FakeShoppe
//

import SwiftUI

struct CartView: View {
    private enum Sheet: Identifiable {
        case checkout, promo, signIn
        var id: Self { self }
    }

    @Environment(ShopStore.self) private var shop
    @Environment(Router.self) private var router
    @Environment(SessionStore.self) private var session
    @Environment(ProfileStore.self) private var profiles
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var confirmClear = false
    @State private var sheet: Sheet?
    @State private var width: CGFloat = 0

    /// Saved items shown under the bag; the rest are in the Wishlist tab.
    private static let savedLimit = 4
    /// From this width the summary stands beside the bag. Not on an iPhone on its side: it is
    /// too short for the whole summary, so Checkout would hide behind the tab bar.
    nonisolated static let sideBySideMinimumWidth: CGFloat = 700

    private var isWide: Bool { width >= Self.sideBySideMinimumWidth && verticalSizeClass != .compact && !dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        // A Group rather than a VStack, so the List is the screen's root scroll view
        // and the large title collapses as it scrolls.
        Group {
            if shop.cart.isEmpty && shop.wishlistItems.isEmpty {
                empty
            } else {
                List {
                    if shop.cart.isEmpty {
                        empty.listRowBackground(Color.clear).listRowSeparator(.hidden)
                    } else {
                        bagSections
                    }
                    savedSection
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .scrollsToTop(on: .cart)
                .safeAreaInset(edge: .bottom) {
                    if !shop.cart.isEmpty && !isWide { checkoutBar }
                }
                // An inset rather than a stack: the List stays the root scroll view.
                .safeAreaInset(edge: .trailing, spacing: 0) {
                    if !shop.cart.isEmpty && isWide { sidePanel }
                }
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .background(Color.ground)
        .navigationTitle("Bag")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if !shop.cart.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear", role: .destructive) { confirmClear = true }.tint(Color.danger)
                        // Attached to the button so the popover points at it.
                        .confirmationDialog("Remove everything from your bag?", isPresented: $confirmClear, titleVisibility: .visible) {
                            Button("Clear Bag", role: .destructive) { withMotion(.standard) { shop.clearCart() } }
                        }
                }
            }
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .checkout: CheckoutView(name: profiles.profile.name)
            case .promo: PromoCodeSheet()
            case .signIn: SignInToCheckOutSheet()
            }
        }
    }

    private var empty: some View {
        EmptyStateView(
            title: String(localized: "Your bag is empty"),
            systemImage: "bag",
            message: String(localized: "Items you add to your bag will show up here."),
            actionTitle: String(localized: "Start Shopping")
        ) { router.showTab(.shop) }
    }

    @ViewBuilder
    private var bagSections: some View {
        Section {
            ForEach(shop.cart) { line in
                if let item = shop.catalog.item(id: line.itemID) {
                    CartRow(item: item, line: line)
                }
            }
            .listRowBackground(Color.surface)
        }
        .id(ScrollTop.id)

        if !isWide {
            Section {
                promoRow
                OrderSummaryCard(totals: shop.totals(), promo: shop.promo)
                    .padding(.vertical, Spacing.sm)
            } header: {
                ListNote("Summary")
            } footer: {
                ListNote("You choose how it's delivered in the next step.")
            }
            .listRowBackground(Color.surface)
        }
    }

    @ViewBuilder
    private var promoRow: some View {
        if let promo = shop.promo {
            HStack {
                Label(String(localized: "\(promo.code), \(promo.percentOff)% off"), systemImage: "tag.fill")
                    .foregroundStyle(Color.success)
                Spacer()
                Button("Remove") { withMotion(.standard) { shop.promo = nil } }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Remove code \(promo.code)")
            }
        } else {
            Button("Have a Code?", systemImage: "tag") { sheet = .promo }.modifier(WordsFirst())
        }
    }

    /// The summary and Checkout beside the bag, always in sight while the list scrolls.
    private var sidePanel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                Text("Summary").font(.section).accessibilityAddTraits(.isHeader)
                promoRow
                    .buttonStyle(.link)
                    .frame(minHeight: 44)
                OrderSummaryCard(totals: shop.totals(), promo: shop.promo)
                checkoutButton
                Text("You choose how it's delivered in the next step.")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            }
            .padding(Spacing.lg)
            .background(Color.surface, in: RoundedRectangle(Radius.xl))
            .padding(.trailing, Spacing.lg)
            .padding(.vertical, Spacing.lg)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: min(360, width * 0.42))
    }

    @ViewBuilder
    private var savedSection: some View {
        let saved = shop.wishlistItems
        if !saved.isEmpty {
            Section(heading: "Saved for Later") {
                ForEach(saved.prefix(Self.savedLimit)) { item in
                    VStack(alignment: .leading, spacing: 0) {
                        Button { router.push(.product(id: item.id)) } label: {
                            ProductRow(item: item).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        MoveToBagButton(item: item) { Text("Move to Bag") }
                            .font(.footnote.weight(.semibold))
                            .buttonStyle(.link)
                    }
                }
                if saved.count > Self.savedLimit {
                    Button("See All \(saved.count) Saved Items") { router.showTab(.wishlist) }
                }
            }
            .listRowBackground(Color.surface)
        }
    }

    private var checkoutBar: some View {
        checkoutButton
            .padding(.horizontal)
            .padding(.vertical, Spacing.sm)
            .background(.bar)
    }

    private var checkoutButton: some View {
        // At the largest sizes the amount stays in the summary, so the button leaves room for the bag.
        Button(dynamicTypeSize.isAccessibilitySize ? "Checkout" : "Checkout · \(Money.text(shop.totals().totalCents))") {
            sheet = session.currentUser == nil ? .signIn : .checkout
        }
        .buttonStyle(.primary)
    }
}

#Preview {
    NavigationStack { CartView() }.previewEnvironment()
}
