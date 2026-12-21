//
//  CategoriesGrid.swift
//  FakeShoppe
//

import SwiftUI

struct CategoriesGrid: View {
    @EnvironmentObject private var router: Router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Two tiles per row, or one at accessibility text sizes so category names aren't cut off.
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Spacing.md), count: dynamicTypeSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: Spacing.lg) {
            ForEach(Catalog.categories.prefix(6), id: \.self) { category in
                let items = Catalog.items(in: category)
                CategoryTile(name: category, itemCount: items.count, cover: items.first) {
                    router.search(for: category)
                }
                .accessibilityHint("Shows products in this category")
            }
        }
        .padding(.horizontal)
    }
}
