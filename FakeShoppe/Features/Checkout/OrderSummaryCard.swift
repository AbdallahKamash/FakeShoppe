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
        guard let missing = totals.centsToFreeShipping else { return String(localized: "You've got free standard delivery") }
        return String(localized: "You're \(Money.text(missing)) away from free delivery")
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
                row(String(localized: "Subtotal"), Money.text(totals.subtotalCents))
                if let promo, totals.discountCents > 0 {
                    row(String(localized: "Code \(promo.code)"), "−" + Money.text(totals.discountCents), color: .success)
                }
                row(String(localized: "\(delivery.title) delivery"), totals.shippingCents == 0 ? String(localized: "Free") : Money.text(totals.shippingCents))
                row(String(localized: "Total"), Money.text(agreedTotalCents ?? totals.totalCents), font: .section)
                    .padding(.top, Spacing.xs)
                if totals.saleSavingsCents + totals.discountCents > 0 {
                    row(String(localized: "You save"), Money.text(totals.saleSavingsCents + totals.discountCents), font: .footnote, color: .success)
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
        var parts = [String(localized: "Subtotal \(Money.text(totals.subtotalCents))")]
        if totals.discountCents > 0 { parts.append(String(localized: "discount \(Money.text(totals.discountCents))")) }
        let shipping = totals.shippingCents == 0 ? String(localized: "Free") : Money.text(totals.shippingCents)
        parts.append(String(localized: "\(delivery.title) delivery \(shipping)", comment: "Spoken. The delivery option, then its price or Free."))
        parts.append(String(localized: "total \(Money.text(agreedTotalCents ?? totals.totalCents))"))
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
