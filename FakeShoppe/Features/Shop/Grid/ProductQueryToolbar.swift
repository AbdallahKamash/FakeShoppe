//
//  ProductQueryToolbar.swift
//  FakeShoppe
//

import SwiftUI

/// Sort and Filter for a grid of products.
struct ProductQueryToolbar: ToolbarContent {
    @Binding var query: ProductQuery
    let total: Int
    @State private var isFiltering = false

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Menu {
                Picker("Sort by", selection: $query.sort) {
                    ForEach(ProductQuery.Sort.allCases) { sort in Text(sort.title).tag(sort) }
                }
            } label: {
                Label("Sort", systemImage: "arrow.up.arrow.down")
            }
            .accessibilityValue(query.sort.title)

            Button {
                isFiltering = true
            } label: {
                Label("Filter", systemImage: query.filterCount > 0 ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease")
            }
            .accessibilityValue(query.filterCount == 0 ? "" : "\(query.filterCount) on")
            .sheet(isPresented: $isFiltering) {
                FilterSheet(query: $query, total: total)
            }
        }
    }
}

/// The filters in one sheet. Every change applies at once, and the button counts what's left.
struct FilterSheet: View {
    @Binding var query: ProductQuery
    let total: Int
    @Environment(\.dismiss) private var dismiss

    private static let prices = [2500, 5000, 10000, 20000]
    private static let clothingSizes = ["XS", "S", "M", "L", "XL", "XXL"]
    private static let shoeSizes = (38...46).map(String.init)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    VStack(spacing: 0) {
                        Toggle("On sale", isOn: $query.onSale).frame(minHeight: 44)
                        Divider()
                        Toggle("In stock", isOn: $query.inStock).frame(minHeight: 44)
                    }
                    group(String(localized: "Price")) {
                        ForEach(Self.prices, id: \.self) { price in
                            CategoryChip(title: String(localized: "Under \(Money.text(price).replacing(/[.,]00/, with: ""))"), isOn: query.maxPriceCents == price) {
                                query.maxPriceCents = query.maxPriceCents == price ? nil : price
                            }
                        }
                    }
                    group(String(localized: "Colour")) {
                        ForEach(ColorFamily.allCases) { family in
                            CategoryChip(title: family.rawValue.localizedTerm, isOn: query.colors.contains(family), swatch: family.swatch) {
                                toggle(family, in: &query.colors)
                            }
                        }
                    }
                    group(String(localized: "Clothing size")) { sizeChips(Self.clothingSizes) }
                    group(String(localized: "Shoe size (EU)")) { sizeChips(Self.shoeSizes) }
                }
                .padding(Spacing.lg)
            }
            .background(Color.ground)
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Clear") { query.clearFilters() }.disabled(query.filterCount == 0)
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button("Show \(total) items") { dismiss() }
                    .buttonStyle(.primary)
                    .padding(Spacing.lg)
                    .background(.bar)
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func group(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            ChipFlow { content() }
        }
    }

    private func sizeChips(_ sizes: [String]) -> some View {
        ForEach(sizes, id: \.self) { size in
            CategoryChip(title: size, isOn: query.sizes.contains(size)) { toggle(size, in: &query.sizes) }
        }
    }

    private func toggle<Value: Hashable>(_ value: Value, in set: inout Set<Value>) {
        if set.remove(value) == nil { set.insert(value) }
    }
}

/// The filters that are on, each removable with a tap.
struct ActiveFilterChips: View {
    @Binding var query: ProductQuery

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Spacing.sm) {
                if query.onSale { chip(String(localized: "On sale")) { query.onSale = false } }
                if query.inStock { chip(String(localized: "In stock")) { query.inStock = false } }
                if let price = query.maxPriceCents { chip(String(localized: "Under \(Money.text(price))")) { query.maxPriceCents = nil } }
                ForEach(query.colors.sorted { $0.rawValue < $1.rawValue }) { color in
                    chip(color.rawValue.localizedTerm) { query.colors.remove(color) }
                }
                ForEach(query.sizes.sorted(), id: \.self) { size in
                    chip(String(localized: "Size \(size)")) { query.sizes.remove(size) }
                }
                Button("Clear all") { withMotion(.standard) { query.clearFilters() } }
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.link)
            }
            .padding(.horizontal, Spacing.lg)
        }
        .scrollIndicators(.hidden)
    }

    private func chip(_ title: String, remove: @escaping () -> Void) -> some View {
        Button { withMotion(.standard) { remove() } } label: {
            HStack(spacing: Spacing.xs) {
                Text(title)
                Image(systemName: "xmark").font(.caption2.weight(.bold))
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.brand)
            .padding(.horizontal, Spacing.md)
            .frame(minHeight: 34)
            .background(Color.brandSoft, in: Capsule())
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), filter")
        .accessibilityHint("Removes this filter")
    }
}
