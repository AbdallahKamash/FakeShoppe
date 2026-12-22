//
//  CategoryRail.swift
//  FakeShoppe
//

import SwiftUI

/// The categories as round pictures with names; each opens that category's grid.
struct CategoryRail: View {
    @Environment(Router.self) private var router
    @ScaledMetric(relativeTo: .footnote) private var diameter: CGFloat = 88

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: Spacing.md) {
                ForEach(Catalog.categories, id: \.self) { category in
                    let items = Catalog.items(in: category)
                    Button {
                        router.push(.products(.category(category)))
                    } label: {
                        VStack(spacing: Spacing.sm) {
                            if let cover = items.first {
                                ProductImage(item: cover, cornerRadius: diameter / 2)
                                    .frame(width: min(diameter, 140), height: min(diameter, 140))
                            }
                            Text(category.localizedTerm)
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Color.textPrimary)
                                .lineLimit(1)
                        }
                        .frame(minWidth: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.card)
                    .accessibilityLabel("\(category.localizedTerm), \(String(localized: "\(items.count) items"))")
                }
            }
            .padding(.horizontal, Spacing.lg)
        }
        .scrollIndicators(.hidden)
    }
}
