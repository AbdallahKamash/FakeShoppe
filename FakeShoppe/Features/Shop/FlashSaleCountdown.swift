//
//  FlashSaleCountdown.swift
//  FakeShoppe
//

import SwiftUI

/// Hours, minutes and seconds left in the flash sale. Shows nothing until the server
/// has said when the sale ends, rather than inventing a deadline.
struct FlashSaleCountdown: View {
    @Environment(\.flashSale) private var flashSale

    var body: some View {
        if let end = flashSale.endsAt {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let left = Self.remaining(until: end, from: context.date)
                HStack(spacing: Spacing.xxs) {
                    digits(left.hours)
                    digits(left.minutes)
                    digits(left.seconds)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Sale ends in \(left.hours) hours, \(left.minutes) minutes")
            }
        }
    }

    /// Grows with the text, so the digits stay inside their box at large text sizes.
    private func digits(_ value: Int) -> some View {
        Text(value, format: .number.precision(.integerLength(2)).grouping(.never))
            .font(.footnote.weight(.bold).monospacedDigit())
            .foregroundStyle(Color.textPrimary)
            .padding(.horizontal, Spacing.xs)
            .frame(minWidth: 28, minHeight: 26)
            .background(Color.surfaceSunken, in: RoundedRectangle(Radius.sm))
    }

    nonisolated static func remaining(until end: Date, from now: Date) -> (hours: Int, minutes: Int, seconds: Int) {
        let total = max(0, Int(end.timeIntervalSince(now).rounded(.down)))
        return (total / 3600, (total % 3600) / 60, total % 60)
    }
}
