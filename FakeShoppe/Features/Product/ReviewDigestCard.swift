//
//  ReviewDigestCard.swift
//  FakeShoppe
//

import SwiftUI

/// "What reviewers say", or nothing at all where the phone can't sum reviews up.
struct ReviewDigestCard: View {
    let reviews: [ProductReview]
    @State private var digest: ReviewDigest?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let digest {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text("What reviewers say").font(.headline).accessibilityAddTraits(.isHeader)
                    if !digest.liked.isEmpty {
                        Label(digest.liked, systemImage: "hand.thumbsup").modifier(WordsFirst())
                    }
                    if !digest.lacking.isEmpty {
                        Label(digest.lacking, systemImage: "hand.thumbsdown").modifier(WordsFirst())
                    }
                    Text("Summed up by Apple Intelligence on this device. It can be wrong.")
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
                .padding(Spacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.surface, in: RoundedRectangle(Radius.lg))
                .transition(.opacity)
            }
        }
        .task(id: reviews) {
            let new = await ReviewDigest.make(from: reviews)
            if !Task.isCancelled { withMotion(.standard) { digest = new } }
        }
    }
}
