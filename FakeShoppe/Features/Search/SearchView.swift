//
//  SearchView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 10/12/2025.
//

import SwiftUI

struct SearchView: View {
    @Environment(Router.self) private var router

    private var results: [Item] { Catalog.search(router.searchQuery) }
    private var trimmedQuery: String { router.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        // The query lives in the router, so other screens can open a search and it is
        // restored after a relaunch.
        @Bindable var router = router
        // A Group rather than a VStack, so the List is the screen's root scroll view
        // and the large title collapses as it scrolls.
        Group {
            if trimmedQuery.isEmpty {
                categoryList
            } else if results.isEmpty {
                ContentUnavailableView.search(text: trimmedQuery)
                    .frame(maxHeight: .infinity)
            } else {
                List {
                    Section {
                        ForEach(results) { item in
                            // A value link: native row highlight and chevron, same typed path.
                            NavigationLink(value: TabRoute.product(id: item.id)) {
                                ProductRow(item: item)
                            }
                        }
                        .listRowBackground(Color.surfaceSunken)
                    } header: {
                        Text("\(results.count) \(results.count == 1 ? "result" : "results")")
                    }
                    .id(ScrollTop.id)
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .scrollsToTop(on: .search)
                .scrollDismissesKeyboard(.immediately)
            }
        }
        .navigationTitle("Search")
        .navigationBarTitleDisplayMode(.large)
        // The system search field, in the navigation bar's drawer and always shown:
        // with the default placement it stayed hidden until a pull-down. iOS handles
        // the keyboard, clear and cancel buttons itself.
        .searchable(text: $router.searchQuery,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Products or categories")
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
        .searchSuggestions {
            // Categories that match what has been typed so far; picking one fills it in.
            ForEach(SearchSuggestions.categories(matching: router.searchQuery), id: \.self) { category in
                Label(category, systemImage: "square.grid.2x2")
                    .searchCompletion(category)
            }
        }
    }

    /// Shown before the user types: browse by category.
    private var categoryList: some View {
        List {
            Section("Browse categories") {
                ForEach(Catalog.categories, id: \.self) { category in
                    Button {
                        router.searchQuery = category
                    } label: {
                        HStack {
                            Text(category)
                                .font(.callout)
                                .foregroundStyle(Color.primary)
                            Spacer()
                            Text("\(Catalog.items(in: category).count)")
                                .font(.footnote)
                                .foregroundStyle(Color.secondary)
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Color(uiColor: .tertiaryLabel))
                                .accessibilityHidden(true)
                        }
                    }
                    .accessibilityLabel("\(category), \(Catalog.items(in: category).count) items")
                }
                .listRowBackground(Color.surfaceSunken)
            }
            .id(ScrollTop.id)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .scrollsToTop(on: .search)
    }
}

#Preview {
    NavigationStack { SearchView() }.previewEnvironment()
}
