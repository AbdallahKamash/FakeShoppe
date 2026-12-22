//
//  ReviewListTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@Suite("Review list") struct ReviewListTests {
    private let reviews = [(5, 3.0), (2, 2.0), (5, 1.0), (1, 4.0)].enumerated().map { index, entry in
        ProductReview(id: "r\(index)", author: "A", rating: entry.0, text: "", date: Date(timeIntervalSince1970: entry.1))
    }

    @Test func sorts() {
        #expect(ReviewList().apply(to: reviews).map(\.id) == ["r3", "r0", "r1", "r2"])
        #expect(ReviewList(sort: .highest).apply(to: reviews).map(\.id) == ["r0", "r2", "r1", "r3"])
        #expect(ReviewList(sort: .lowest).apply(to: reviews).map(\.id) == ["r3", "r1", "r0", "r2"])
    }

    @Test func filtersByStars() {
        #expect(ReviewList(stars: 5).apply(to: reviews).map(\.id) == ["r0", "r2"])
        #expect(ReviewList(stars: 3).apply(to: reviews).isEmpty)
    }

    @Test("A hidden review stays hidden after a relaunch, and can be brought back")
    func hides() throws {
        func review(_ id: String, text: String = "Fine.\nReally.") -> ProductReview {
            ProductReview(id: id, author: "Maya R.", rating: 4, text: text, date: .now)
        }
        var hidden = HiddenReviews()
        hidden.hide(review("item4-2"), of: "item4")
        hidden.hide(review("item4-2"), of: "item4")
        #expect(hidden.keys.count == 1)
        var stored = try #require(HiddenReviews(rawValue: hidden.rawValue))
        // The server's copy of the same review has another id.
        #expect(stored.contains(review("7D0C"), of: "item4"))
        #expect(!stored.contains(review("item4-2"), of: "item5"))
        #expect(!stored.contains(review("item4-3", text: "Other"), of: "item4"))
        stored.show(review("7D0C"), of: "item4")
        #expect(stored.rawValue.isEmpty)
    }
}
