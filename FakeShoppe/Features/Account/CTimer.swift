//
//  CTimer.swift
//  FakeShoppe
//

import SwiftUI

struct CTimer: View {
    var showIcon = false
    /// When the sale ends. Defaults to the flash sale's end from the server, or,
    /// before that has loaded, the top of the next hour.
    var endDate: Date? = nil
    @Environment(\.flashSaleEnd) private var flashSaleEnd

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = Self.remaining(until: endDate ?? flashSaleEnd ?? Self.nextHour(after: context.date), from: context.date)
            HStack(spacing: 10) {
                if showIcon {
                    Image(systemName: "stopwatch").font(Font.system(size: 20, weight: .bold, design: .default)).foregroundStyle(Color.brand)
                        .accessibilityHidden(true)
                }
                HStack(spacing: 2) {
                    digitBox(remaining.hours)
                    digitBox(remaining.minutes)
                    digitBox(remaining.seconds)
                }.foregroundStyle(Color.surfaceSunken).font(.subheadline.weight(.heavy))
            }
            .padding(.trailing)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Sale ends in \(remaining.hours) hours, \(remaining.minutes) minutes")
        }
    }

    /// Grows with the text, so the digits stay inside their box at large text sizes.
    private func digitBox(_ value: Int) -> some View {
        Text(value, format: .number.precision(.integerLength(2)).grouping(.never))
            .monospacedDigit()
            .foregroundStyle(Color.primary)
            .padding(.horizontal, 4)
            .frame(minWidth: 30, minHeight: 27)
            .background(Color.surfaceSunken, in: RoundedRectangle(Radius.sm))
    }

    private static func nextHour(after date: Date) -> Date {
        let calendar = Calendar.current
        let startOfHour = calendar.dateInterval(of: .hour, for: date)?.start ?? date
        return calendar.date(byAdding: .hour, value: 1, to: startOfHour) ?? date
    }

    private static func remaining(until end: Date, from now: Date) -> (hours: Int, minutes: Int, seconds: Int) {
        let total = max(0, Int(end.timeIntervalSince(now).rounded(.down)))
        return (total / 3600, (total % 3600) / 60, total % 60)
    }
}
