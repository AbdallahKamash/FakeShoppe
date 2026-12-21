//
//  ProductReview.swift
//  FakeShoppe
//

import Foundation

/// What someone thought of a product.
nonisolated struct ProductReview: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let author: String
    let rating: Int
    let text: String
    let date: Date
}

/// A product's reviews in numbers.
nonisolated struct ReviewSummary: Hashable, Sendable {
    let count: Int
    let average: Double
    /// How many gave each rating, five stars first.
    let distribution: [(stars: Int, count: Int)]

    init(_ reviews: [ProductReview]) {
        count = reviews.count
        average = reviews.isEmpty ? 0 : Double(reviews.reduce(0) { $0 + $1.rating }) / Double(reviews.count)
        distribution = (1...5).reversed().map { stars in (stars, reviews.count { $0.rating == stars }) }
    }

    static func == (a: Self, b: Self) -> Bool {
        a.count == b.count && a.average == b.average && a.distribution.map(\.count) == b.distribution.map(\.count)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(count)
        hasher.combine(average)
    }
}
