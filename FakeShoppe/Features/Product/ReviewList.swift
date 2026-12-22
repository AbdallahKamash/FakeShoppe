//
//  ReviewList.swift
//  FakeShoppe
//

import Foundation

/// Which of a product's reviews are listed, and in what order.
nonisolated struct ReviewList: Hashable, Sendable {
    enum Sort: String, CaseIterable, Identifiable, Sendable {
        case newest, highest, lowest
        var id: Self { self }
        var title: String {
            switch self {
            case .newest: String(localized: "Newest")
            case .highest: String(localized: "Highest Rated")
            case .lowest: String(localized: "Lowest Rated")
            }
        }
    }

    /// Only this many stars; nil for all.
    var stars: Int?
    var sort = Sort.newest

    func apply(to reviews: [ProductReview]) -> [ProductReview] {
        reviews
            .filter { stars == nil || $0.rating == stars }
            .sorted { a, b in
                switch sort {
                case .highest where a.rating != b.rating: a.rating > b.rating
                case .lowest where a.rating != b.rating: a.rating < b.rating
                default: (a.date, a.id) > (b.date, b.id)
                }
            }
    }
}

/// Reviews this person doesn't want to see again, remembered on this phone only.
nonisolated struct HiddenReviews: RawRepresentable, Hashable, Sendable {
    private(set) var ids: [String] = []
    /// Enough for any one person, and small enough for the preferences file.
    static let limit = 200

    init() {}
    init?(rawValue: String) { ids = rawValue.split(separator: "\n").map(String.init) }
    var rawValue: String { ids.joined(separator: "\n") }

    func contains(_ review: ProductReview) -> Bool { ids.contains(review.id) }

    mutating func hide(_ review: ProductReview) {
        guard !contains(review) else { return }
        ids = Array((ids + [review.id]).suffix(Self.limit))
    }

    mutating func show(_ review: ProductReview) { ids.removeAll { $0 == review.id } }
}
