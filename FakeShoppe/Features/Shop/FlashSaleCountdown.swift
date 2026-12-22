//
//  FlashSaleCountdown.swift
//  FakeShoppe
//

import SwiftUI

/// Hours, minutes and seconds left in the flash sale. Shows nothing until the server
/// has said when the sale ends, rather than inventing a deadline.
struct FlashSaleCountdown: View {
    @Environment(\.flashSale) private var flashSale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let end = flashSale.endsAt {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let left = Self.remaining(until: end, from: context.date)
                HStack(alignment: .top, spacing: Spacing.sm) {
                    digits(left.hours, String(localized: "hours", comment: "Under the hours of a countdown"))
                    digits(left.minutes, String(localized: "min", comment: "Under the minutes of a countdown"))
                    digits(left.seconds, String(localized: "sec", comment: "Under the seconds of a countdown"))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Sale ends in \(Duration.seconds(left.hours * 3600 + left.minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .wide)))")
            }
        }
    }

    /// Grows with the text, so the digits stay inside their box at large text sizes.
    private func digits(_ value: Int, _ unit: String) -> some View {
        VStack(spacing: Spacing.xs) {
            // At least two digits: a long sale can have more than 99 hours left.
            Text(value, format: .number.precision(.integerLength(2...)).grouping(.never))
                .font(.hero.monospacedDigit())
                .contentTransition(reduceMotion ? .identity : .numericText(countsDown: true))
                .animation(Motion.standard, value: value)
                .foregroundStyle(Color.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, Spacing.md)
                .frame(minWidth: 64, minHeight: 56)
                .background(Color.onBrand, in: RoundedRectangle(Radius.md))
            Text(unit)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.onBrandSecondary)
        }
    }

    nonisolated static func remaining(until end: Date, from now: Date) -> (hours: Int, minutes: Int, seconds: Int) {
        let total = max(0, Int(end.timeIntervalSince(now).rounded(.down)))
        return (total / 3600, (total % 3600) / 60, total % 60)
    }
}
