//
//  CartRow.swift
//  FakeShoppe
//

import SwiftUI

/// A cart line: product, quantity stepper, and swipe actions.
struct CartRow: View {
    let item: Item
    let line: CartLine
    @Environment(\.flashSale) private var flashSale
    private var quantity: Int { line.quantity }
    private var unitCents: Int { flashSale.currentPriceCents(for: item) }
    @Environment(ShopStore.self) private var shop
    @Environment(Router.self) private var router

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ProductRow(
                item: item,
                detail: [line.variant?.label, "\(Money.text(unitCents)) each"].compactMap(\.self).joined(separator: " · "),
                price: Money.text(unitCents * quantity)
            )
            Stepper(
                "Quantity of \(item.name)",
                value: Binding(
                    get: { quantity },
                    set: { shop.setQuantity($0, for: line.id) }
                ),
                in: 0...ShopStore.maxQuantity
            )
            .labelsHidden()
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .swipeActions(edge: .trailing) {
            Button("Remove", systemImage: "trash", role: .destructive) {
                shop.removeFromCart(line.id)
            }
            Button("Save for Later", systemImage: "heart") {
                if !shop.isWishlisted(item.id) { shop.toggleWishlist(item.id) }
                shop.removeFromCart(line.id)
            }
            .tint(Color.brand)
        }
        .contextMenu {
            Button("View Product", systemImage: "eye") { router.push(.product(id: item.id)) }
            Button("Remove", systemImage: "trash", role: .destructive) { shop.removeFromCart(line.id) }
        }
    }
}
