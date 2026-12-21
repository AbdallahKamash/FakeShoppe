//
//  QuickAddButton.swift
//  FakeShoppe
//

import SwiftUI

/// The "+" on a product card. One tap adds a product that comes in a single variant;
/// otherwise it asks for the size and colour first.
struct QuickAddButton: View {
    let item: Item
    @Environment(ShopStore.self) private var shop
    @Environment(Router.self) private var router
    @Environment(\.toast) private var toast
    @State private var isChoosing = false
    @State private var addCount = 0

    var body: some View {
        Button("Add \(item.name) to Bag", systemImage: "plus") {
            let variants = Catalog.details(of: item.id).variants
            if variants.count > 1 {
                isChoosing = true
            } else {
                add(variants.first?.variant)
            }
        }
        .labelStyle(.iconOnly)
        .font(.subheadline.weight(.bold))
        .foregroundStyle(Color.textPrimary)
        .frame(width: 32, height: 32)
        .background(Color.surface.opacity(0.9), in: Circle())
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
        .padding(Spacing.xxs)
        .sensoryFeedback(.success, trigger: addCount)
        .sheet(isPresented: $isChoosing) {
            VariantSheet(item: item, actionTitle: "Add to Bag") { add($0) }
        }
    }

    private func add(_ variant: ItemVariant?) {
        shop.addToCart(item.id, variant: variant)
        addCount += 1
        toast("Added \(item.name) to your bag.", type: .success,
              action: ToastAction(title: "View Bag") { router.showTab(.cart) })
    }
}
