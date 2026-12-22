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
    @State private var confirmClear = false
    @State private var sheet: Sheet?

    /// Saved items shown under the bag; the rest are in the Wishlist tab.
    private static let savedLimit = 4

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
                    if !shop.cart.isEmpty { checkoutBar }
                }
            }
        }
        .background(Color.ground)
        .navigationTitle("Bag")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if !shop.cart.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear", role: .destructive) { confirmClear = true }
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
            title: "Your bag is empty",
            systemImage: "bag",
            message: "Items you add to your bag will show up here.",
            actionTitle: "Start Shopping"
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

        Section {
            if let promo = shop.promo {
                HStack {
                    Label("\(promo.code), \(promo.percentOff)% off", systemImage: "tag.fill")
                        .foregroundStyle(Color.success)
                    Spacer()
                    Button("Remove") { withMotion(.standard) { shop.promo = nil } }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Remove code \(promo.code)")
                }
            } else {
                Button("Have a Code?", systemImage: "tag") { sheet = .promo }
            }
            OrderSummaryCard(totals: shop.totals(), promo: shop.promo)
                .padding(.vertical, Spacing.sm)
        } header: {
            Text("Summary")
        } footer: {
            Text("You choose how it's delivered in the next step.")
        }
        .listRowBackground(Color.surface)
    }

    @ViewBuilder
    private var savedSection: some View {
        let saved = shop.wishlistItems
        if !saved.isEmpty {
            Section("Saved for Later") {
                ForEach(saved.prefix(Self.savedLimit)) { item in
                    VStack(alignment: .leading, spacing: 0) {
                        Button { router.push(.product(id: item.id)) } label: {
                            ProductRow(item: item).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        MoveToBagButton(item: item) { Text("Move to Bag") }
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Color.brand)
                            .buttonStyle(.borderless)
                            .frame(minHeight: 44)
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
        // At the largest sizes the amount stays in the summary, so the button leaves room for the bag.
        Button(dynamicTypeSize.isAccessibilitySize ? "Checkout" : "Checkout · \(Money.text(shop.totals().totalCents))") {
            sheet = session.currentUser == nil ? .signIn : .checkout
        }
        .buttonStyle(.primary)
        .padding(.horizontal)
        .padding(.vertical, Spacing.sm)
        .background(.bar)
    }
}

#Preview {
    NavigationStack { CartView() }.previewEnvironment()
}
