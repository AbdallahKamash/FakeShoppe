//
//  SearchView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 10/12/2025.
//

import SwiftUI

struct SearchView: View {
    @Environment(Router.self) private var router
    @FocusState private var isSearchFocused: Bool

    private var results: [Item] { Catalog.search(router.searchQuery) }
    private var trimmedQuery: String { router.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                SideTitle(title: "Search", size: 28)
                Spacer()
            }
            searchField
                .padding(.horizontal)
                .padding(.bottom, 8)

            if trimmedQuery.isEmpty {
                categoryList
            } else if results.isEmpty {
                ContentUnavailableView.search(text: trimmedQuery)
                    .frame(maxHeight: .infinity)
            } else {
                List {
                    Section {
                        ForEach(results) { item in
                            Button {
                                router.push(.product(id: item.id))
                            } label: {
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
    }

    @ViewBuilder
    private var searchField: some View {
        @Bindable var router = router
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("Products or categories", text: $router.searchQuery)
                .font(.callout.weight(.semibold))
                .focused($isSearchFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            if !router.searchQuery.isEmpty {
                Button {
                    router.searchQuery = ""
                    isSearchFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.leading, 14)
        .frame(minHeight: 44)
        .background(Color.surfaceSunken, in: RoundedRectangle(Radius.xl))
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
    SearchView().previewEnvironment()
}
