//
//  DeliveryOption.swift
//  FakeShoppe
//

import Foundation

/// How an order gets to the shopper. The prices are the server's (`place_order`); the
/// app shows them so the total is known before ordering.
nonisolated enum DeliveryOption: String, CaseIterable, Codable, Hashable, Identifiable, Sendable {
    case standard, express, pickup

    /// Standard delivery is free from here, after discounts.
    static let freeShippingThresholdCents = 7500

    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: String(localized: "Standard")
        case .express: String(localized: "Express")
        case .pickup: String(localized: "Pickup")
        }
    }

    var symbolName: String {
        switch self {
        case .standard: "shippingbox"
        case .express: "bolt"
        case .pickup: "storefront"
        }
    }

    /// - Parameter spentCents: the subtotal after discounts.
    func costCents(spentCents: Int) -> Int {
        switch self {
        case .standard: spentCents >= Self.freeShippingThresholdCents ? 0 : 599
        case .express: 1499
        case .pickup: 0
        }
    }

    /// Working days until it arrives, earliest and latest.
    private var workingDays: (Int, Int) {
        switch self {
        case .standard: (3, 5)
        case .express: (1, 2)
        case .pickup: (1, 1)
        }
    }

    /// The first and last day it should arrive when ordered at `date`.
    func estimate(from date: Date = .now, calendar: Calendar = .current) -> ClosedRange<Date> {
        func adding(_ days: Int) -> Date {
            var day = calendar.startOfDay(for: date), left = days
            while left > 0 {
                day = calendar.date(byAdding: .day, value: 1, to: day) ?? day.addingTimeInterval(86_400)
                if !calendar.isDateInWeekend(day) { left -= 1 }
            }
            return day
        }
        return adding(workingDays.0)...adding(workingDays.1)
    }

    /// "Arrives Fri, 25 Dec – Tue, 29 Dec", or "Ready …" for a pickup.
    func arrivalText(from date: Date = .now) -> String {
        let days = estimateText(from: date)
        return self == .pickup ? String(localized: "Ready \(days)", comment: "When an order can be picked up. The placeholder is a day or a range of days.")
            : String(localized: "Arrives \(days)", comment: "When an order arrives. The placeholder is a day or a range of days.")
    }

    /// "Fri, 25 Dec – Tue, 29 Dec", in the shopper's language.
    func estimateText(from date: Date = .now) -> String {
        let range = estimate(from: date)
        let style = Date.FormatStyle.dateTime.weekday(.abbreviated).day().month(.abbreviated)
        let first = range.lowerBound.formatted(style)
        return range.lowerBound == range.upperBound ? first
            : String(localized: "\(first) – \(range.upperBound.formatted(style))", comment: "A range of days, the earlier one first.")
    }
}
