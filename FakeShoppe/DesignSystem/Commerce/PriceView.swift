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
    var salePrice: Double? = nil
    var font: Font = .price
    var showsDiscount = true

    private static let currency = FloatingPointFormatStyle<Double>.Currency(code: "USD")

    private var percentOff: Int? {
        guard let salePrice, price > 0, salePrice < price else { return nil }
        return Int(((price - salePrice) / price * 100).rounded())
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
            if let salePrice, let percentOff {
                Text(salePrice, format: Self.currency)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.textPrimary)
                Text(price, format: Self.currency)
                    .strikethrough()
                    .foregroundStyle(Color.textSecondary)
                if showsDiscount {
                    Sticker(text: "−\(percentOff)%")
                        .alignmentGuide(.firstTextBaseline) { $0[.firstTextBaseline] }
                }
            } else {
                Text(price, format: Self.currency)
                    .foregroundStyle(Color.textPrimary)
            }
        }
        .font(font)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let now = (salePrice ?? price).formatted(Self.currency)
        guard salePrice != nil, let percentOff else { return now }
        return "\(now), was \(price.formatted(Self.currency)), \(percentOff)% off"
    }
}

extension PriceView {
    /// The item's price, with its sale price when it is on sale.
    init(item: Item, font: Font = .price, showsDiscount: Bool = true) {
        self.init(price: item.price, salePrice: item.salePrice, font: font, showsDiscount: showsDiscount)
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
