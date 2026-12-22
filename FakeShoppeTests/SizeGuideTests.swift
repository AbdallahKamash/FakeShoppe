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
                // As shown, too: a measurement must never point at two sizes.
                for inInches in [false, true] {
                    let texts = [smaller, larger].map { SizeGuide.text($0.ranges[column], inInches: inInches, locale: Locale(identifier: "en_US")) }
                    let ends = texts.map { $0.split(separator: "–").compactMap { Double($0) } }
                    #expect(ends[0][1] < ends[1][0], "\(texts)")
                }
            }
        }
    }

    @Test func units() {
        let english = Locale(identifier: "en_US")
        #expect(SizeGuide.text(94...101, inInches: false, locale: english) == "94–101")
        #expect(SizeGuide.text(94...101, inInches: true, locale: english) == "37–39.8")
        #expect(SizeGuide.text(26...26.6, inInches: false, locale: english) == "26–26.6")
    }
}
