//
//  PriceView.swift
//  FakeShoppe
//

import SwiftUI

/// Renders every price in the app (see DESIGN.md → Colour, "Sale is not a colour").
///
/// A regular price is plain. A sale shows the sale price in semibold, the
/// original struck through, and a yellow sticker with the percent off.
/// Prices use US dollars formatted for the shopper's locale.
struct PriceView: View {
    let price: Double
    /// A fixed sale price. For an item, the running flash sale decides instead.
    var fixedSalePrice: Double?
    private var item: Item?
    var font: Font = .price
    var showsDiscount = true

    @Environment(\.flashSale) private var flashSale

    init(price: Double, salePrice: Double? = nil, font: Font = .price, showsDiscount: Bool = true) {
        self.price = price
        fixedSalePrice = salePrice
        self.font = font
        self.showsDiscount = showsDiscount
    }

    /// The item's price, with its sale price while it is on sale.
    init(item: Item, font: Font = .price, showsDiscount: Bool = true) {
        self.init(price: item.price, font: font, showsDiscount: showsDiscount)
        self.item = item
    }

    private var salePrice: Double? {
        guard let item else { return fixedSalePrice }
        return flashSale.salePriceCents(for: item).map { Double($0) / 100 }
    }

    private static let currency = FloatingPointFormatStyle<Double>.Currency(code: "USD")

    private var percentOff: Int? {
        guard let salePrice, price > 0, salePrice < price else { return nil }
        return Int(((price - salePrice) / price * 100).rounded())
    }

    var body: some View {
        Group {
            if let salePrice, let percentOff {
                // One line when it fits; otherwise the sticker, then the struck price, move down.
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                        sale(salePrice)
                        original
                        sticker(percentOff)
                    }
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                            sale(salePrice)
                            original
                        }
                        sticker(percentOff)
                    }
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        sale(salePrice)
                        original
                        sticker(percentOff)
                    }
                }
            } else {
                Text(price, format: Self.currency)
                    .foregroundStyle(Color.textPrimary)
            }
        }
        .font(font)
        .lineLimit(1)
        // Last resort in a very narrow column at the largest text sizes: shrink, never overflow.
        .minimumScaleFactor(0.6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private func sale(_ value: Double) -> some View {
        Text(value, format: Self.currency)
            .fontWeight(.semibold)
            .foregroundStyle(Color.textPrimary)
    }

    private var original: some View {
        Text(price, format: Self.currency)
            .strikethrough()
            .foregroundStyle(Color.textSecondary)
    }

    @ViewBuilder
    private func sticker(_ percent: Int) -> some View {
        if showsDiscount {
            Sticker(text: "−\(percent)%")
                .fixedSize()
        }
    }

    private var accessibilityText: String {
        let now = (salePrice ?? price).formatted(Self.currency)
        guard salePrice != nil, let percentOff else { return now }
        return String(localized: "\(now), was \(price.formatted(Self.currency)), \(percentOff)% off")
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Spacing.md) {
        PriceView(price: 45)
        PriceView(price: 59.99, salePrice: 47.99)
        PriceView(price: 129, salePrice: 103.2, font: .title3)
    }
    .padding()
}
