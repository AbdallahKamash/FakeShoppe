//
//  ProductImage.swift
//  FakeShoppe
//

import SwiftUI

/// The product photo, or the category symbol until photos exist. Decorative
/// (the card or page names the product), so hidden from VoiceOver.
struct ProductImage: View {
    let item: Item
    var cornerRadius: CGFloat = Radius.sm

    var body: some View {
        RemoteImage(url: item.imageUrl, fallbackSymbol: item.symbolName)
            .clipShape(RoundedRectangle(cornerRadius))
            .accessibilityHidden(true)
    }
}
