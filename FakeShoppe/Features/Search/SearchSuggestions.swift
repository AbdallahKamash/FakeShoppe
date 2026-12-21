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

    /// Product names containing `query`, best match first.
    static func products(matching query: String, limit: Int = 5) -> [Item] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard query.count > 1 else { return [] }
        return Array(ProductQuery(text: query).run().filter { $0.name.localizedStandardContains(query) }.prefix(limit))
    }

    /// The category whose name is nearest to a search that found nothing ("shoos" → Shoes),
    /// or nil when none is close.
    static func closestCategory(to query: String, in categories: [String] = Catalog.categories) -> String? {
        let query = query.lowercased()
        guard query.count > 2 else { return nil }
        let nearest = categories.map { category in
            // People type the singular too: "hoody" is nearer to "hoodie" than "hoodies".
            let name = category.lowercased()
            let singular = name.hasSuffix("s") ? String(name.dropLast()) : name
            return (category, min(distance(query, name), distance(query, singular)))
        }.min { $0.1 < $1.1 }
        guard let nearest, nearest.1 <= max(2, nearest.0.count / 3) else { return nil }
        return nearest.0
    }

    /// Edit distance: letters to add, remove or change to turn one word into the other.
    static func distance(_ a: String, _ b: String) -> Int {
        let b = Array(b)
        var row = Array(0...b.count)
        for (i, letter) in a.enumerated() {
            var previous = row[0]
            row[0] = i + 1
            for j in b.indices {
                let substitution = previous + (letter == b[j] ? 0 : 1)
                previous = row[j + 1]
                row[j + 1] = min(substitution, row[j] + 1, row[j + 1] + 1)
            }
        }
        return row[b.count]
    }
}
