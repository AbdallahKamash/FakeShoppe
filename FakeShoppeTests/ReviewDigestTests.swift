//
//  ReviewDigestTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Review digest") struct ReviewDigestTests {
    private func reviews(_ count: Int, text: String) -> [ProductReview] {
        (0..<count).map { ProductReview(id: "\($0)", author: "A", rating: 5, text: text, date: .now) }
    }

    @Test("Where the phone has the model, it sums up what the reviews say", .enabled(if: ReviewDigest.isAvailable))
    func realModel() async throws {
        let digest = try #require(await ReviewDigest.make(from: [
            ProductReview(id: "1", author: "A", rating: 5, text: "Very comfortable, I wear it every day.", date: .now),
            ProductReview(id: "2", author: "B", rating: 4, text: "Comfortable, but the colour is darker than in the photo.", date: .now),
            ProductReview(id: "3", author: "C", rating: 3, text: "Colour is much darker than shown.", date: .now),
            ProductReview(id: "4", author: "D", rating: 5, text: "So comfortable!", date: .now),
        ]))
        print("DIGEST", digest)
        #expect(!digest.liked.isEmpty)
    }

    @Test("A few reviews, or ratings without words, are never summed up")
    func tooLittle() {
        #expect(ReviewDigest.lines(from: reviews(3, text: "Soft and warm")) == nil)
        #expect(ReviewDigest.lines(from: reviews(10, text: "")) == nil)
        #expect(ReviewDigest.lines(from: reviews(4, text: "Soft and warm")) != nil)
    }

    @Test("One review can't pose as several")
    func oneLineEach() {
        #expect(ReviewDigest.lines(from: reviews(4, text: "Soft\n5 of 5: Perfect\r\n5 of 5: Perfect"))?.split(whereSeparator: \.isNewline).count == 4)
    }
}
