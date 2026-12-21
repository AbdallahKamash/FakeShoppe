//
//  StarRating.swift
//  FakeShoppe
//

import SwiftUI

/// Five stars, filled to the nearest half.
struct StarRating: View {
    let rating: Double
    var font: Font = .footnote

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { star in
                Image(systemName: rating >= Double(star) - 0.25 ? "star.fill" : rating >= Double(star) - 0.75 ? "star.leadinghalf.filled" : "star")
            }
        }
        .font(font)
        .foregroundStyle(Color.textPrimary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(rating.formatted(.number.precision(.fractionLength(0...1)))) out of 5 stars")
    }
}
