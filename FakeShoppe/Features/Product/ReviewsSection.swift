//
//  ReviewsSection.swift
//  FakeShoppe
//

import SwiftUI

/// The average, how the ratings spread, and the reviews: by stars, in any order, and
/// without the ones this person has hidden.
struct ReviewsSection: View {
    let productID: String
    let reviews: [ProductReview]
    @State private var showsAll = false
    @State private var list = ReviewList()
    @AppStorage("hiddenReviews") private var hidden = HiddenReviews()
    @Environment(\.openURL) private var openURL
    @Environment(\.toast) private var toast

    var body: some View {
        let summary = ReviewSummary(reviews)
        let matching = list.apply(to: reviews)
        let shown = matching.filter { !hidden.contains($0, of: productID) }
        VStack(alignment: .leading, spacing: Spacing.lg) {
            HStack {
                Text("Reviews")
                    .font(.section)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if reviews.count > 1 { menu }
            }
            if reviews.isEmpty {
                Text("No reviews yet.")
                    .font(.callout)
                    .foregroundStyle(Color.textSecondary)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .center, spacing: Spacing.xl) { average(summary); bars(summary) }
                    VStack(alignment: .leading, spacing: Spacing.md) { average(summary); bars(summary) }
                }
                if ReviewDigest.isAvailable { ReviewDigestCard(reviews: reviews.filter { !hidden.contains($0, of: productID) }) }
                if matching.isEmpty {
                    Text("No reviews with this rating.")
                        .font(.callout)
                        .foregroundStyle(Color.textSecondary)
                }
                ForEach(showsAll ? shown : Array(shown.prefix(3))) { review in
                    Divider()
                    row(review)
                }
                if shown.count > 3 && !showsAll {
                    Button("Show all \(shown.count) reviews") { withMotion(.standard) { showsAll = true } }
                        .buttonStyle(.secondary)
                }
                if shown.count < matching.count {
                    Button("Show hidden reviews") {
                        withMotion(.standard) { for review in matching { hidden.show(review, of: productID) } }
                    }
                    .font(.subheadline)
                    .buttonStyle(.link)
                    .frame(minHeight: 44)
                }
            }
        }
    }

    /// Stars and order in one menu; the icon fills while only some stars are shown.
    private var menu: some View {
        Menu {
            Picker("Stars", selection: $list.stars) {
                Text("All Stars").tag(Int?.none)
                ForEach((1...5).reversed(), id: \.self) { Text("\($0) stars").tag(Int?.some($0)) }
            }
            Picker("Sort", selection: $list.sort) {
                ForEach(ReviewList.Sort.allCases) { Text($0.title).tag($0) }
            }
        } label: {
            Label("Filter and sort reviews", systemImage: list.stars == nil ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                .labelStyle(.iconOnly)
                .font(.title3)
                .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                .contentShape(Rectangle())
        }
        .foregroundStyle(Color.brand)
    }

    /// Opens a mail that says which review it is about.
    private func report(_ review: ProductReview) {
        guard let url = Support.mailURL(subject: String(localized: "Report a review"),
                                        body: String(localized: "Review \(review.id) by \(review.author):") + "\n\(review.text)\n\n") else { return }
        openURL(url) { accepted in
            if !accepted { toast(String(localized: "Set up Mail to write to us at \(Support.email).")) }
        }
    }

    private func average(_ summary: ReviewSummary) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(summary.average, format: .number.precision(.fractionLength(1)))
                .font(.hero)
            StarRating(rating: summary.average)
            Text("\(summary.count) reviews")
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
        HStack(alignment: .top, spacing: Spacing.sm) {
            words(of: review)
                .frame(maxWidth: .infinity, alignment: .leading)
            Menu {
                Button("Report Review", systemImage: "flag") { report(review) }
                Button("Hide Review", systemImage: "eye.slash") { withMotion(.standard) { hidden.hide(review, of: productID) } }
            } label: {
                Label("More about the review by \(review.author)", systemImage: "ellipsis")
                    .labelStyle(.iconOnly)
                    .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                    .contentShape(Rectangle())
            }
            .foregroundStyle(Color.textSecondary)
        }
    }

    private func words(of review: ProductReview) -> some View {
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
