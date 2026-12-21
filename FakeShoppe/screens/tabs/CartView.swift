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
    @EnvironmentObject private var router: Router
    @State private var confirmClear = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                SideTitle(title: "Cart", size: 28)
                Spacer()
                if !shop.cart.isEmpty {
                    Button("Clear", role: .destructive) { confirmClear = true }
                        .font(.callout.weight(.semibold))
                        .frame(minHeight: 44)
                        // Attached to the button so the popover points at it.
                        .confirmationDialog("Remove everything from your cart?", isPresented: $confirmClear, titleVisibility: .visible) {
                            Button("Clear Cart", role: .destructive) { shop.clearCart() }
                        }
                        .padding(.trailing)
                }
            }

            if shop.cart.isEmpty {
                ContentUnavailableView {
                    Label("Your cart is empty", systemImage: "cart")
                } description: {
                    Text("Items you add to your cart will show up here.")
                } actions: {
                    Button("Start Shopping") { router.showTab(.shop) }
                        .buttonStyle(.borderedProminent)
                        .tint(Color.brand)
                }
                .frame(maxHeight: .infinity)
            } else {
                List {
                    Section {
                        ForEach(shop.cart) { line in
                            if let item = fakeItemsByID[line.itemID] {
                                CartRow(item: item, quantity: line.quantity)
                            }
                        }
                        .listRowBackground(Color.surfaceSunken)
                    } footer: {
                        Text("Swipe left on an item to remove it or save it for later.")
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .safeAreaInset(edge: .bottom) {
                    checkoutBar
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

/// A cart line: product, quantity stepper, and swipe actions.
private struct CartRow: View {
    let item: Item
    let quantity: Int
    @Environment(ShopStore.self) private var shop
    @EnvironmentObject private var router: Router

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ProductRow(
                item: item,
                detail: "\(item.currentPrice.formatted(.currency(code: "USD"))) each · Qty \(quantity)",
                price: (item.currentPrice * Double(quantity)).formatted(.currency(code: "USD"))
            )
            Stepper(
                "Quantity of \(item.name)",
                value: Binding(
                    get: { quantity },
                    set: { shop.setQuantity($0, for: item.id) }
                ),
                in: 0...ShopStore.maxQuantity
            )
            .labelsHidden()
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .swipeActions(edge: .trailing) {
            Button("Remove", systemImage: "trash", role: .destructive) {
                shop.removeFromCart(item.id)
            }
            Button("Save for Later", systemImage: "heart") {
                if !shop.isWishlisted(item.id) { shop.toggleWishlist(item.id) }
                shop.removeFromCart(item.id)
            }
            .tint(Color.brand)
        }
        .contextMenu {
            Button("View Product", systemImage: "eye") { router.push(.product(id: item.id)) }
            Button("Remove", systemImage: "trash", role: .destructive) { shop.removeFromCart(item.id) }
        }
    }
}

#Preview {
    CartView().previewEnvironment()
}
