//
//  ProductGridView.swift
//  FakeShoppe
//

import SwiftUI

/// A "See all" screen: a collection, category or the flash sale, with sort and filters.
struct ProductGridView: View {
    @Environment(ShopServices.self) private var services
    @Environment(\.flashSale) private var flashSale
    @State private var model: ProductGridModel

    init(source: GridSource) {
        _model = State(initialValue: ProductGridModel(query: ProductQuery(source: source)))
    }

    var body: some View {
        ScrollView {
            ProductResults(model: model)
        }
        .background(Color.ground)
        .onChange(of: flashSale, initial: true) { model.sale = flashSale }
        .refreshable { await model.load(from: services.catalog) }
        .task(id: model.query) { await model.load(from: services.catalog) }
        .navigationTitle(model.query.source.title)
        .navigationBarTitleDisplayMode(.large)
        .toolbar { ProductQueryToolbar(query: $model.query, total: model.total) }
    }
}

/// A query's results: the count, the active filters and the grid, in every state.
/// Shared by "See all" and Search.
struct ProductResults: View {
    @Bindable var model: ProductGridModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(ShopServices.self) private var services

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            if model.query.filterCount > 0 {
                ActiveFilterChips(query: $model.query)
            }
            if let words = model.query.understood {
                UnderstoodSearch(words: words) { model.query.takesWordsLiterally = true }
            }
            if model.isLoading && model.items.isEmpty {
                LoadingStateView(shape: .grid)
            } else if model.items.isEmpty {
                empty
            } else {
                Text("\(model.total) items")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .padding(.horizontal, Spacing.lg)
                AdaptiveGrid {
                    ForEach(model.items) { item in
                        ProductCard(item: item, style: .grid, sourceID: "grid")
                    }
                }
                .padding(.horizontal, Spacing.lg)
                .opacity(model.isLoading ? 0.5 : 1)
                if model.hasMore {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 60)
                        // The spinner coming into view asks for the next page.
                        .task(id: model.items.count) { await model.loadMore(from: services.catalog) }
                        .accessibilityLabel("Loading more")
                }
            }
        }
        .padding(.vertical, Spacing.sm)
        // Loading ends together with the new items, also when their number stays the same.
        .animation(Motion.standard, value: model.isLoading)
        .onChange(of: model.total) { _, total in
            AccessibilityNotification.Announcement(String(localized: "\(total) items")).post()
        }
    }

    @ViewBuilder
    private var empty: some View {
        let text = model.query.trimmedText
        if model.query.filterCount > 0 {
            EmptyStateView(title: String(localized: "Nothing matches your filters"), systemImage: "line.3.horizontal.decrease.circle",
                           message: String(localized: "Try removing a filter or two."), actionTitle: String(localized: "Clear Filters")) {
                model.query.clearFilters()
            }
            .padding(.top, Spacing.xxl)
        } else if text.isEmpty {
            EmptyStateView(title: String(localized: "Nothing here right now"), systemImage: "shippingbox",
                           message: String(localized: "Check back soon."))
                .padding(.top, Spacing.xxl)
        } else {
            VStack(spacing: Spacing.md) {
                ContentUnavailableView.search(text: text)
                if let suggestion = SearchSuggestions.closestCategory(to: text) {
                    Button("Did you mean \(suggestion)?") { model.query.text = suggestion }
                        .buttonStyle(.secondary)
                        .frame(maxWidth: 320)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, Spacing.xxl)
        }
    }
}

#Preview {
    NavigationStack { ProductGridView(source: .category("Shoes")) }.previewEnvironment()
}
