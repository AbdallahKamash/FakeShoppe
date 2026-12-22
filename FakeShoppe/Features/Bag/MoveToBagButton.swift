//
//  MoveToBagButton.swift
//  FakeShoppe
//

import SwiftUI

/// Moves a saved item to the bag, asking for a size and colour when there is a choice.
struct MoveToBagButton<Label: View>: View {
    let item: Item
    @ViewBuilder let label: Label
    @Environment(ShopStore.self) private var shop
    @Environment(Router.self) private var router
    @Environment(\.toast) private var toast
    @State private var isChoosing = false

    var body: some View {
        Button {
            let variants = Catalog.details(of: item.id).variants
            if variants.count > 1 { isChoosing = true } else { move(variants.first?.variant) }
        } label: { label }
        .accessibilityLabel("Move \(item.name) to Bag")
        .accessibilityInputLabels(["Move to Bag", "Move \(item.name) to Bag"])
        .sheet(isPresented: $isChoosing) {
            VariantSheet(item: item, actionTitle: String(localized: "Move to Bag")) { move($0) }
        }
    }

    private func move(_ variant: ItemVariant?) {
        withMotion(.quick) { shop.moveToCart(item.id, variant: variant) }
        toast(String(localized: "Moved \(item.name) to your bag."), type: .success,
              action: router.selectedTab == .cart ? nil : ToastAction(title: String(localized: "View Bag")) { router.showTab(.cart) })
    }
}
