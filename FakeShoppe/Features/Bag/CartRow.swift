//
//  CartRow.swift
//  FakeShoppe
//

import SwiftUI

struct CartRow: View {
    let item: Item
    let line: CartLine
    @Environment(\.flashSale) private var flashSale
    @Environment(\.toast) private var toast
    @Environment(ShopStore.self) private var shop
    @Environment(Router.self) private var router

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Side by side, or stacked where large text leaves no room.
    private var controls: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.sm)) : AnyLayout(HStackLayout())
    }

    private var unitCents: Int { flashSale.currentPriceCents(for: item) }

    private var detail: String {
        [line.variant?.label, line.quantity > 1 ? String(localized: "\(Money.text(unitCents)) each") : nil].compactMap(\.self).joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Button {
                router.push(.product(id: item.id))
            } label: {
                ProductRow(item: item, detail: detail.isEmpty ? nil : detail, price: Money.text(unitCents * line.quantity))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the product page")
            controls {
                Button("Save for Later") { saveForLater() }
                    .font(.footnote.weight(.semibold))
                    .buttonStyle(.link)
                    .accessibilityLabel("Save \(item.name) for later")
                    .accessibilityInputLabels(["Save for Later", "Save \(item.name) for later"])
                if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: Spacing.sm) }
                QuantityStepper(itemName: item.name, quantity: line.quantity) { quantity in
                    if quantity == 0 { remove() } else { withMotion(.standard) { shop.setQuantity(quantity, for: line.id) } }
                }
            }
        }
        .swipeActions(edge: .trailing) {
            Button("Remove", systemImage: "trash", role: .destructive) { remove() }
            Button("Save for Later", systemImage: "heart") { saveForLater() }
                .tint(Color.brand)
        }
        .contextMenu {
            Button("View Product", systemImage: "eye") { router.push(.product(id: item.id)) }
            Button("Save for Later", systemImage: "heart") { saveForLater() }
            Button("Remove", systemImage: "trash", role: .destructive) { remove() }
        }
    }

    private func remove() {
        guard let index = shop.cart.firstIndex(where: { $0.id == line.id }) else { return }
        let removed = shop.cart[index]
        withMotion(.quick) { shop.removeFromCart(line.id) }
        toast(String(localized: "Removed \(item.name)."), action: ToastAction(title: String(localized: "Undo")) {
            withMotion(.quick) { shop.restore(removed, at: index) }
        })
    }

    private func saveForLater() {
        withMotion(.quick) { shop.saveForLater(line.id) }
        toast(String(localized: "Saved \(item.name) for later."), type: .success)
    }
}
