//
//  OrderSummaryCard.swift
//  FakeShoppe
//

import SwiftUI

/// What an order costs, line by line, with how far free delivery is.
struct OrderSummaryCard: View {
    let totals: OrderTotals
    var promo: PromoCode?
    var delivery: DeliveryOption = .standard
    /// Shown as the total instead, when the server gave another one.
    var agreedTotalCents: Int?
    var showsFreeShippingBar = true

    private var freeShippingText: String {
        guard let missing = totals.centsToFreeShipping else { return "You've got free standard delivery" }
        return "You're \(Money.text(missing)) away from free delivery"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            if showsFreeShippingBar {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Label(freeShippingText, systemImage: totals.centsToFreeShipping == nil ? "checkmark.circle.fill" : "shippingbox")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(totals.centsToFreeShipping == nil ? Color.success : Color.textPrimary)
                    ProgressView(value: Double(min(totals.subtotalCents - totals.discountCents, DeliveryOption.freeShippingThresholdCents)),
                                 total: Double(DeliveryOption.freeShippingThresholdCents))
                        .tint(totals.centsToFreeShipping == nil ? Color.success : Color.brand)
                        .accessibilityHidden(true)
                }
                Divider()
            }
            VStack(spacing: Spacing.sm) {
                row("Subtotal", Money.text(totals.subtotalCents))
                if let promo, totals.discountCents > 0 {
                    row("Code \(promo.code)", "−" + Money.text(totals.discountCents), color: .success)
                }
                row("\(delivery.title) delivery", totals.shippingCents == 0 ? "Free" : Money.text(totals.shippingCents))
                row("Total", Money.text(agreedTotalCents ?? totals.totalCents), font: .section)
                    .padding(.top, Spacing.xs)
                if totals.saleSavingsCents + totals.discountCents > 0 {
                    row("You save", Money.text(totals.saleSavingsCents + totals.discountCents), font: .footnote, color: .success)
                }
            }
            // VoiceOver hears the amounts as one sentence.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spokenTotals)
        }
        .animation(Motion.standard, value: totals)
    }

    private func row(_ title: String, _ value: String, font: Font = .callout, color: Color = .textPrimary) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                Text(title).fixedSize()
                Spacer(minLength: Spacing.sm)
                Text(value).monospacedDigit().fixedSize()
            }
            VStack(alignment: .leading) {
                Text(title).fixedSize(horizontal: false, vertical: true)
                Text(value).monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(font)
        .foregroundStyle(color)
    }

    private var spokenTotals: String {
        var parts = ["Subtotal \(Money.text(totals.subtotalCents))"]
        if totals.discountCents > 0 { parts.append("discount \(Money.text(totals.discountCents))") }
        parts.append("\(delivery.title) delivery \(totals.shippingCents == 0 ? "free" : Money.text(totals.shippingCents))")
        parts.append("total \(Money.text(agreedTotalCents ?? totals.totalCents))")
        return parts.joined(separator: ", ")
    }
}

#Preview {
    VStack(spacing: Spacing.xl) {
        OrderSummaryCard(totals: OrderTotals(subtotalCents: 4500, listTotalCents: 5200))
        OrderSummaryCard(totals: OrderTotals(subtotalCents: 12000, promo: PromoCode(code: "WELCOME10", percentOff: 10)),
                         promo: PromoCode(code: "WELCOME10", percentOff: 10))
    }
    .padding()
}
