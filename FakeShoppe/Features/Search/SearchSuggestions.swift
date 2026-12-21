//
//  SearchSuggestions.swift
//  FakeShoppe
//

import Foundation

/// What the Search tab suggests while the user types. UI-free, so it can be tested.
///
/// Categories are offered as suggestions rather than search scopes: there are eight
/// of them, too many for the segmented scope bar on an iPhone, and the browse list
/// already shows them all before anything is typed.
nonisolated enum SearchSuggestions {
    /// Categories whose name contains `query` (case- and diacritic-insensitive), in
    /// the catalogue's order. Nothing for an empty query, and not a category that is
    /// already typed in full, since picking it would change nothing.
    static func categories(matching query: String, in categories: [String] = Catalog.categories) -> [String] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        return categories.filter {
            $0.localizedStandardContains(query) && $0.localizedCaseInsensitiveCompare(query) != .orderedSame
        }
    }
}
