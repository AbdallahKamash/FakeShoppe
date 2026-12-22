//
//  QuantityStepper.swift
//  FakeShoppe
//

import SwiftUI

/// A compact − 2 + control. At one, the minus becomes a bin, so removing is never a surprise.
struct QuantityStepper: View {
    let itemName: String
    let quantity: Int
    let onChange: (Int) -> Void
    /// Grows with the text, up to twice the size.
    @ScaledMetric(relativeTo: .footnote) private var scaledSide = 44.0
    private var side: CGFloat { min(max(scaledSide, 44), 88) }

    var body: some View {
        HStack(spacing: 0) {
            button(quantity == 1 ? "trash" : "minus", quantity - 1)
            Text("\(quantity)")
                .font(.callout.weight(.semibold))
                .monospacedDigit()
                .frame(minWidth: 28)
                .padding(.horizontal, side > 60 ? Spacing.sm : 0)
            button("plus", quantity + 1)
                .disabled(quantity >= ShopStore.maxQuantity)
        }
        .foregroundStyle(Color.textPrimary)
        .background(Color.surface, in: Capsule())
        .overlay { Capsule().strokeBorder(Color.hairline) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Quantity of \(itemName)")
        .accessibilityValue("\(quantity)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment where quantity < ShopStore.maxQuantity: onChange(quantity + 1)
            // Removing has its own action, so swiping down stops at one.
            case .decrement where quantity > 1: onChange(quantity - 1)
            default: break
            }
        }
        .accessibilityAction(named: "Remove") { onChange(0) }
    }

    private func button(_ symbol: String, _ newValue: Int) -> some View {
        Button { onChange(newValue) } label: {
            Image(systemName: symbol)
                .font(.footnote.weight(.bold))
                .frame(width: side, height: side)
                .contentShape(Rectangle())
        }
        // In a list row, a plain style keeps each button tappable on its own.
        .buttonStyle(.borderless)
    }
}
