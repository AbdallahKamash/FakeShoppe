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
                    if !digest.liked.isEmpty { point(String(localized: "Liked"), digest.liked) }
                    if !digest.lacking.isEmpty { point(String(localized: "Could be better"), digest.lacking) }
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

    /// Named in words: a thumb up or down says nothing to VoiceOver.
    private func point(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.footnote.weight(.semibold)).foregroundStyle(Color.textSecondary)
            Text(text)
        }
        .accessibilityElement(children: .combine)
    }
}
