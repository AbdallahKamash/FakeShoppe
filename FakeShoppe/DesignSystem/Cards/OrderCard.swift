//
//  OrderCard.swift
//  FakeShoppe
//

import SwiftUI

/// One order in the Orders list: number, status, date and the first few items.
/// The order model arrives in Phase 4; this card takes plain values until then.
struct OrderCard: View {
    let orderNumber: String
    let status: String
    let statusDetail: String
    /// Status is "yours and active" until delivered, so it uses the brand tint.
    var isComplete = false
    let items: [Item]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            AdaptiveRow(alignment: .firstTextBaseline) {
                Text("Order \(orderNumber)")
                    .font(.headline)
                    .foregroundStyle(Color.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Label(status, systemImage: isComplete ? "checkmark.circle.fill" : "shippingbox.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(isComplete ? Color.success : Color.brand)
            }
            Text(statusDetail)
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)
            HStack(spacing: Spacing.sm) {
                ForEach(items.prefix(4)) { item in
                    ProductImage(item: item, cornerRadius: Radius.md)
                        .frame(width: 52, height: 65)
                }
                if items.count > 4 {
                    Text("+\(items.count - 4)")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.textSecondary)
                }
            }
        }
        .padding(Spacing.lg)
        .background(Color.surface, in: RoundedRectangle(Radius.lg))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    VStack(spacing: Spacing.md) {
        OrderCard(orderNumber: "FS-10482", status: "Shipped", statusDetail: "Arrives Thursday, 24 December", items: Array(Catalog.all.prefix(3)))
        OrderCard(orderNumber: "FS-10391", status: "Delivered", statusDetail: "Delivered 12 December", isComplete: true, items: Array(Catalog.all.prefix(6)))
    }
    .padding()
    .background(Color.ground)
}
