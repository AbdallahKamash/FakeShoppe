//
//  UnderstoodSearch.swift
//  FakeShoppe
//

import SwiftUI

/// Says how a search was read ("Hoodie, Blue, Under $60.00"), with a way back to the exact words.
struct UnderstoodSearch: View {
    let words: SearchWords
    let searchExactly: () -> Void

    private var parts: [String] {
        var parts = words.text.isEmpty ? [] : [words.text.localizedCapitalized.localizedTerm]
        parts += words.colors.map(\.rawValue.localizedTerm).sorted()
        parts += words.sizes.sorted().map { String(localized: "Size \($0)") }
        if let price = words.maxPriceCents { parts.append(String(localized: "Under \(Money.text(price))")) }
        if words.onSale { parts.append(String(localized: "On sale")) }
        if words.inStock { parts.append(String(localized: "In stock")) }
        return parts
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Label("Showing \(parts.formatted(.list(type: .and, width: .narrow)))", systemImage: "sparkle.magnifyingglass")
                .modifier(WordsFirst())
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            Button("Search my exact words", action: searchExactly)
                .font(.subheadline)
                .buttonStyle(.link)
                .frame(minHeight: 44)
        }
        .padding(.horizontal, Spacing.lg)
    }
}

#Preview {
    UnderstoodSearch(words: SearchWords("navy hoodie under $60")) {}
}
