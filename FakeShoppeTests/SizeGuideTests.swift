//
//  SizeGuideTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@Suite("Size guide") struct SizeGuideTests {
    @Test("Every product that asks for a size has a guide that covers all its sizes")
    func coversTheCatalog() throws {
        for item in Catalog.all where item.category != "Accessories" {
            let selection = VariantSelection(stock: Catalog.details(of: item.id).variants)
            let guide = SizeGuide(category: item.category, sizes: selection.sizes)
            if selection.asksForSize {
                #expect(try #require(guide, "\(item.name)").rows.map(\.size).sorted() == selection.sizes.sorted(), "\(item.name)")
            } else {
                #expect(guide == nil, "\(item.name)")
            }
        }
    }

    @Test("Bigger sizes are bigger, and never overlap", arguments: ["Shirts", "Shoes", "Hats"])
    func grows(category: String) throws {
        let guide = try #require(SizeGuide(category: category, sizes: Catalog.sizes))
        for column in guide.measurements.indices {
            for (smaller, larger) in zip(guide.rows, guide.rows.dropFirst()) {
                #expect(smaller.ranges[column].upperBound < larger.ranges[column].upperBound)
                #expect(smaller.ranges[column].lowerBound < larger.ranges[column].lowerBound)
            }
        }
    }

    @Test func units() {
        let english = Locale(identifier: "en_US")
        #expect(SizeGuide.text(94...101, inInches: false, locale: english) == "94–101")
        #expect(SizeGuide.text(94...101, inInches: true, locale: english) == "37–40")
        #expect(SizeGuide.text(26...26.6, inInches: false, locale: english) == "26–26.6")
    }
}
