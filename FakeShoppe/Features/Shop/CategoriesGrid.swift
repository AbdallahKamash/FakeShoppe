//
//  CategoriesGrid.swift
//  FakeShoppe
//

import SwiftUI

struct CategoriesGrid: View {
    @Environment(Router.self) private var router

    var body: some View {
        // Two tiles per row on a phone, more on a wider screen, and fewer at
        // accessibility text sizes so category names aren't cut off.
        AdaptiveGrid {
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
