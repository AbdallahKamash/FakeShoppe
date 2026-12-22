//
//  LocalizationTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

/// The string catalog is complete: nothing in the app appears untranslated in Arabic.
struct LocalizationTests {
    private struct StringCatalog: Decodable {
        struct Entry: Decodable {
            var shouldTranslate: Bool?
            var localizations: [String: Localization]?
        }

        struct Localization: Decodable {
            var stringUnit: Unit?
            var variations: Variations?
            var values: [String] { [stringUnit?.value].compactMap(\.self) + (variations?.plural?.values.compactMap(\.stringUnit?.value) ?? []) }
        }

        struct Variations: Decodable { var plural: [String: Localization]? }
        struct Unit: Decodable { var value: String }
        var strings: [String: Entry]
    }

    private static func catalog() throws -> StringCatalog {
        let file = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appending(path: "Shared/Localizable.xcstrings")
        return try JSONDecoder().decode(StringCatalog.self, from: Data(contentsOf: file))
    }

    private static func arabic() throws -> Bundle {
        try #require(Bundle.main.url(forResource: "ar", withExtension: "lproj").flatMap(Bundle.init(url:)))
    }

    @Test("Every text has an Arabic translation")
    func complete() throws {
        let missing = try Self.catalog().strings.filter { $0.value.shouldTranslate != false && $0.value.localizations?["ar"]?.values.isEmpty != false }
        #expect(missing.isEmpty, "\(missing.keys.sorted())")
    }

    /// Arabic counts in six ways; without all of them some numbers read wrongly.
    @Test("Arabic plurals have every form")
    func plurals() throws {
        for (key, entry) in try Self.catalog().strings {
            guard let forms = entry.localizations?["ar"]?.variations?.plural else { continue }
            #expect(Set(forms.keys) == ["zero", "one", "two", "few", "many", "other"], "\(key)")
        }
    }

    @Test("Counts are written as a person would", arguments: [(1, "1 item"), (2, "2 items"), (0, "0 items")])
    func englishCounts(count: Int, text: String) {
        #expect(String(localized: "\(count) items", locale: Locale(identifier: "en_US")) == text)
    }

    /// A range of days has no letters of its own, so without a mark it would read backwards.
    @Test("Arabic texts without letters say they run right to left")
    func direction() throws {
        for (key, entry) in try Self.catalog().strings {
            for value in entry.localizations?["ar"]?.values ?? [] where !value.contains(/[\u{0621}-\u{064A}]/) {
                #expect(value.hasPrefix("\u{200F}"), "\(key)")
            }
        }
    }

    @Test("Words from the shop's data are translated, unknown ones stay as they are")
    func terms() throws {
        let bundle = try Self.arabic()
        for word in Catalog.categories + ColorFamily.allCases.map(\.rawValue) + ProductQuery.Scope.allCases.map(\.rawValue) + WishlistView.Order.allCases.map(\.rawValue) {
            #expect(bundle.localizedString(forKey: word, value: nil, table: nil) != word, "\(word)")
        }
        #expect("Something new".localizedTerm == "Something new")
    }
}
