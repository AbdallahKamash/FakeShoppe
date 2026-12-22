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
            Group {
                if let cover {
                    ProductImage(item: cover, cornerRadius: 0)
                } else {
                    Color.brandBand
                }
            }
            .aspectRatio(4 / 5, contentMode: .fit)
            // A scrim so the white name stays readable on any photo.
            .overlay {
                LinearGradient(colors: [.black.opacity(0), .black.opacity(0.3), .black.opacity(0.8)], startPoint: .top, endPoint: .bottom)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(name.localizedTerm)
                        .font(.hero)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text("\(itemCount) items").font(.footnote.weight(.semibold))
                }
                .foregroundStyle(Color.onBrand)
                .padding(Spacing.md)
            }
            .clipShape(RoundedRectangle(Radius.xl))
            .contentShape(Rectangle())
        }
        .buttonStyle(.card)
        .accessibilityLabel("\(name.localizedTerm), \(String(localized: "\(itemCount) items"))")
    }
}

#Preview {
    AdaptiveGrid {
        ForEach(Catalog.categories.prefix(4), id: \.self) { category in
            let items = Catalog.items(in: category)
            CategoryTile(name: category, itemCount: items.count, cover: items.first) {}
        }
    }
    .padding()
    .background(Color.ground)
    .previewEnvironment()
}
