//
//  CartView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 10/12/2025.
//

import SwiftUI

struct CartView: View {
    @Environment(\.toast) private var toast
    @Environment(ShopStore.self) private var shop
    @Environment(Router.self) private var router
    @State private var confirmClear = false

    var body: some View {
        // A Group rather than a VStack, so the List is the screen's root scroll view
        // and the large title collapses as it scrolls.
        Group {
            if shop.cart.isEmpty {
                EmptyStateView(
                    title: "Your cart is empty",
                    systemImage: "cart",
                    message: "Items you add to your cart will show up here.",
                    actionTitle: "Start Shopping"
                ) { router.showTab(.shop) }
            } else {
                List {
                    Section {
                        ForEach(shop.cart) { line in
                            if let item = shop.catalog.item(id: line.itemID) {
                                CartRow(item: item, quantity: line.quantity)
                            }
                        }
                        .listRowBackground(Color.surfaceSunken)
                    } footer: {
                        Text("Swipe left on an item to remove it or save it for later.")
                    }
                    .id(ScrollTop.id)
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .scrollsToTop(on: .cart)
                .safeAreaInset(edge: .bottom) {
                    checkoutBar
                }
            }
        }
        .navigationTitle("Cart")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if !shop.cart.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear", role: .destructive) { confirmClear = true }
                        // Attached to the button so the popover points at it.
                        .confirmationDialog("Remove everything from your cart?", isPresented: $confirmClear, titleVisibility: .visible) {
                            Button("Clear Cart", role: .destructive) { shop.clearCart() }
                        }
                }
            }
        }
    }

    private var totalLabel: some View {
        Text("Total (\(shop.cartCount) \(shop.cartCount == 1 ? "item" : "items"))")
            .font(.callout)
    }

    private var totalAmount: some View {
        Text(shop.cartTotal.formatted(.currency(code: "USD")))
            .font(.section)
    }

    private var checkoutBar: some View {
        VStack(spacing: 8) {
            // Side by side when it fits; stacked at large text sizes so neither part breaks mid-word.
            ViewThatFits(in: .horizontal) {
                HStack {
                    totalLabel.fixedSize()
                    Spacer()
                    totalAmount.fixedSize()
                }
                VStack(alignment: .leading) {
                    totalLabel
                    totalAmount
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
            Button("Checkout") {
                toast.comingSoon("Checkout")
            }
            .buttonStyle(.primary)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.bar)
    }
}

#Preview {
    NavigationStack { CartView() }.previewEnvironment()
}
