//
//  SearchView.swift
//  FakeShoppe
//

import SwiftUI
import TipKit

/// Search: recent and popular searches and the categories, then results as you type.
struct SearchView: View {
    @Environment(Router.self) private var router
    @Environment(ShopStore.self) private var shop
    @Environment(ShopServices.self) private var services
    @Environment(\.flashSale) private var flashSale
    @State private var model = ProductGridModel(query: ProductQuery())
    @State private var tips = TipGroup(.ordered) {
        ShopTips.SearchLikeYouTalk()
        ShopTips.Scan()
    }

    private static let popular = ["Denim", "Sneakers", "Leather", "Hoodie", "Watch", "Black"]

    private var isSearching: Bool {
        !router.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        // The query lives in the router, so other screens can open a search and it is
        // restored after a relaunch.
        @Bindable var router = router
        ScrollView {
            Group {
                if isSearching {
                    VStack(alignment: .leading, spacing: 0) {
                        scopes
                        ProductResults(model: model)
                    }
                } else {
                    home
                }
            }
            .id(ScrollTop.id)
        }
        .background(Color.ground)
        .scrollsToTop(on: .search)
        .scrollDismissesKeyboard(.immediately)
        .navigationTitle("Search")
        .navigationBarTitleDisplayMode(.large)
        // The system search field, in the navigation bar's drawer and always shown:
        // with the default placement it stayed hidden until a pull-down. iOS handles
        // the keyboard, clear and cancel buttons itself.
        .searchable(text: $router.searchQuery,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: String(localized: "Products or categories"))
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
        .searchSuggestions {
            ForEach(SearchSuggestions.categories(matching: router.searchQuery), id: \.self) { category in
                Label(category.localizedTerm, systemImage: "square.grid.2x2").searchCompletion(category)
            }
            ForEach(SearchSuggestions.products(matching: router.searchQuery)) { item in
                Label(item.name, systemImage: "magnifyingglass").searchCompletion(item.name)
            }
        }
        .onChange(of: flashSale, initial: true) { model.sale = flashSale }
        .onSubmit(of: .search) {
            shop.rememberSearch(router.searchQuery)
            if model.query.understood != nil { ShopTips.SearchLikeYouTalk().invalidate(reason: .actionPerformed) }
        }
        .toolbar {
            if isSearching {
                ProductQueryToolbar(query: $model.query, total: model.total)
            } else {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Scan a product code", systemImage: "barcode.viewfinder") {
                        ShopTips.Scan().invalidate(reason: .actionPerformed)
                        router.isScanning = true
                    }
                }
            }
        }
        .sheet(isPresented: $router.isScanning) {
            CodeScannerView { id in router.push(.product(id: id)) }
        }
        .onChange(of: router.searchQuery, initial: true) { _, text in
            guard text != model.query.text else { return }
            model.query.text = text
            model.query.takesWordsLiterally = false
        }
        // Each keystroke cancels the search before it; only a 300 ms pause sends one.
        .task(id: model.query) {
            guard isSearching else { return }
            await model.load(from: services.catalog, debounce: .milliseconds(300))
            // Someone who stops and looks at the results meant this search.
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled, !model.items.isEmpty { shop.rememberSearch(model.query.text) }
        }
    }

    /// The parts of the shop to search in. On the page rather than in `.searchScopes`: for a
    /// tapped chip or a restored search, the system's bar lies over the first result.
    private var scopes: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Spacing.sm) {
                ForEach(ProductQuery.Scope.allCases) { scope in
                    CategoryChip(title: scope.rawValue.localizedTerm, isOn: model.query.scope == scope) {
                        withMotion(.standard) { model.query.scope = scope }
                    }
                }
            }
            .padding(.horizontal, Spacing.lg)
        }
        .scrollIndicators(.hidden)
    }

    private var home: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            TipView(tips.currentTip)
                .shopTipStyle()
                .padding(.horizontal, Spacing.lg)
            if !shop.recentSearches.isEmpty {
                SectionHeader(title: String(localized: "Recent")) {
                    Button("Clear") { withMotion(.standard) { shop.clearRecentSearches() } }
                        .font(.subheadline.weight(.semibold))
                        .buttonStyle(.link)
                        .padding(.trailing, Spacing.lg)
                        .accessibilityLabel("Clear recent searches")
                }
                searchChips(shop.recentSearches)
            }
            SectionHeader(title: String(localized: "Popular"))
            searchChips(Self.popular)
            SectionHeader(title: String(localized: "Categories"))
            AdaptiveGrid {
                ForEach(Catalog.categories, id: \.self) { category in
                    let items = Catalog.items(in: category)
                    CategoryTile(name: category, itemCount: items.count, cover: items.first) {
                        router.push(.products(.category(category)))
                    }
                }
            }
            .padding(.horizontal, Spacing.lg)
        }
        .padding(.bottom, Spacing.xxl)
    }

    private func searchChips(_ searches: [String]) -> some View {
        ChipFlow {
            ForEach(searches, id: \.self) { text in
                CategoryChip(title: text, isOn: false) { router.searchQuery = text }
                    .accessibilityHint("Searches for \(text)")
            }
        }
        .padding(.horizontal, Spacing.lg)
    }
}

#Preview {
    NavigationStack { SearchView() }.previewEnvironment()
}
