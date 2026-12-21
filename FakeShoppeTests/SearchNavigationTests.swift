//
//  SearchNavigationTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Search navigation")
struct SearchNavigationTests {
    private let categories = ["Shirts", "Pants", "Hoodies", "Shoes", "Bags", "Watches", "Hats", "Accessories"]

    // MARK: Suggestions

    @Test(arguments: ["", "   ", "\n"])
    func noSuggestionsForAnEmptyQuery(query: String) {
        #expect(SearchSuggestions.categories(matching: query, in: categories).isEmpty)
    }

    @Test func suggestionsMatchAnyPartOfTheNameIgnoringCase() {
        #expect(SearchSuggestions.categories(matching: "SH", in: categories) == ["Shirts", "Shoes"])
        #expect(SearchSuggestions.categories(matching: "ats", in: categories) == ["Hats"])
        #expect(SearchSuggestions.categories(matching: " wat ", in: categories) == ["Watches"])
    }

    @Test func suggestionsKeepTheCatalogueOrder() {
        #expect(SearchSuggestions.categories(matching: "s", in: categories) == categories)
    }

    @Test func aCategoryTypedInFullIsNotSuggested() {
        #expect(SearchSuggestions.categories(matching: "watches", in: categories).isEmpty)
        #expect(SearchSuggestions.categories(matching: "Hat", in: categories) == ["Hats"])
    }

    @Test func noSuggestionsWhenNothingMatches() {
        #expect(SearchSuggestions.categories(matching: "xyz", in: categories).isEmpty)
    }

    @Test func suggestionsUseTheBundledCategoriesByDefault() {
        let suggested = SearchSuggestions.categories(matching: "a")
        #expect(!suggested.isEmpty)
        #expect(suggested.allSatisfy { Catalog.categories.contains($0) })
    }

    // MARK: The Shop tab's search button

    /// The button calls `showTab(.search)`: it opens Search on its first screen,
    /// even if a product was left open there, and keeps what was typed.
    @Test func searchButtonOpensSearchOnItsFirstScreen() {
        let router = Router()
        router.replaceWith(.homepage)
        router.select(.search)
        router.searchQuery = "Watches"
        router.push(.product(id: "some-product"))
        router.select(.shop)

        router.showTab(.search)

        #expect(router.selectedTab == .search)
        #expect(router.tabPaths.search.isEmpty)
        #expect(router.searchQuery == "Watches")
    }
}
