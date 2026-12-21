//
//  CartRow.swift
//  FakeShoppe
//

import SwiftUI

/// A cart line: product, quantity stepper, and swipe actions.
struct CartRow: View {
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
