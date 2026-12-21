//
//  CategoryTile.swift
//  FakeShoppe
//

import SwiftUI

/// A category: one cover photo, the name and how many items it holds.
struct CategoryTile: View {
    let name: String
    let itemCount: Int
    /// The item whose photo stands for the category.
    let cover: Item?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Group {
                    if let cover {
                        ProductImage(item: cover, cornerRadius: Radius.lg)
                    } else {
                        RoundedRectangle(Radius.lg).fill(Color.surfaceSunken)
                    }
                }
                .aspectRatio(1, contentMode: .fit)
                HStack(alignment: .firstTextBaseline) {
                    Text(name)
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)
                    Spacer(minLength: Spacing.xs)
                    Text(itemCount, format: .number)
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(Color.textSecondary)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), \(itemCount) items")
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    LazyVGrid(columns: [GridItem(.flexible(), spacing: Spacing.md), GridItem(.flexible())], spacing: Spacing.md) {
        ForEach(Catalog.categories.prefix(4), id: \.self) { category in
            let items = Catalog.items(in: category)
            CategoryTile(name: category, itemCount: items.count, cover: items.first) {}
        }
    }
    .padding()
    .background(Color.ground)
    .previewEnvironment()
}
