//
//  ReviewsSection.swift
//  FakeShoppe
//

import SwiftUI

/// The average, how the ratings spread, and the newest reviews.
struct ReviewsSection: View {
    let reviews: [ProductReview]
    @State private var showsAll = false

    var body: some View {
        let summary = ReviewSummary(reviews)
        VStack(alignment: .leading, spacing: Spacing.lg) {
            Text("Reviews")
                .font(.section)
                .accessibilityAddTraits(.isHeader)
            if reviews.isEmpty {
                Text("No reviews yet.")
                    .font(.callout)
                    .foregroundStyle(Color.textSecondary)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .center, spacing: Spacing.xl) { average(summary); bars(summary) }
                    VStack(alignment: .leading, spacing: Spacing.md) { average(summary); bars(summary) }
                }
                ForEach(showsAll ? reviews : Array(reviews.prefix(3))) { review in
                    Divider()
                    row(review)
                }
                if reviews.count > 3 && !showsAll {
                    Button("Show all \(reviews.count) reviews") { withMotion(.standard) { showsAll = true } }
                        .buttonStyle(.secondary)
                }
            }
        }
    }

    private func average(_ summary: ReviewSummary) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(summary.average, format: .number.precision(.fractionLength(1)))
                .font(.hero)
            StarRating(rating: summary.average)
            Text("\(summary.count) \(summary.count == 1 ? "review" : "reviews")")
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)
        }
        .fixedSize()
        .accessibilityElement(children: .combine)
    }

    private func bars(_ summary: ReviewSummary) -> some View {
        VStack(spacing: Spacing.xs) {
            ForEach(summary.distribution, id: \.stars) { entry in
                HStack(spacing: Spacing.sm) {
                    Text(entry.stars, format: .number)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Color.textSecondary)
                    ProgressView(value: Double(entry.count), total: Double(max(summary.count, 1)))
                        .tint(Color.textPrimary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(entry.stars) stars")
                .accessibilityValue("\(entry.count)")
            }
        }
        .frame(minWidth: 140)
    }

    private func row(_ review: ProductReview) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            AdaptiveRow {
                StarRating(rating: Double(review.rating))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(review.date, format: .relative(presentation: .named))
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
            }
            if !review.text.isEmpty {
                Text(review.text).font(.callout)
            }
            Text(review.author)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }
}
