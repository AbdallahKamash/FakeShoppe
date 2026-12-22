//
//  OrderTimeline.swift
//  FakeShoppe
//

import SwiftUI

/// The steps of an order, with when each one happened.
struct OrderTimeline: View {
    let order: Order
    let events: [OrderEvent]
    @ScaledMetric(relativeTo: .footnote) private var circle = 32.0

    nonisolated struct Step: Hashable, Identifiable {
        let status: Order.Status
        let date: Date?
        let isDone: Bool
        var id: Order.Status { status }
    }

    /// Reached steps carry their date where it is known; a cancelled order ends there.
    nonisolated static func steps(for order: Order, events: [OrderEvent]) -> [Step] {
        func date(_ status: Order.Status) -> Date? {
            events.first { $0.status == status }?.happenedAt
                ?? (status == .placed ? order.placedAt : status == order.status ? order.statusChangedAt : nil)
        }
        if order.status == .cancelled {
            let reached = Order.Status.journey.filter { status in status == .placed || events.contains { $0.status == status } }
            return (reached + [.cancelled]).map { Step(status: $0, date: date($0), isDone: true) }
        }
        let current = Order.Status.journey.firstIndex(of: order.status) ?? 0
        return Order.Status.journey.enumerated().map { index, status in
            Step(status: status, date: index <= current ? date(status) : nil, isDone: index <= current)
        }
    }

    private func title(_ status: Order.Status) -> String {
        guard order.isPickup else { return status.title }
        return switch status {
        case .outForDelivery: String(localized: "Ready for Pickup")
        case .delivered: String(localized: "Picked Up")
        default: status.title
        }
    }

    var body: some View {
        let steps = Self.steps(for: order, events: events)
        VStack(alignment: .leading, spacing: 0) {
            ForEach(steps) { step in
                HStack(alignment: .top, spacing: Spacing.md) {
                    VStack(spacing: 0) {
                        Image(systemName: step.isDone ? step.status.symbolName : "circle")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(step.isDone ? Color.onBrandTint : Color.textSecondary)
                            .frame(width: circle, height: circle)
                            .background(step.isDone ? (step.status == .cancelled ? Color.danger : Color.brand) : Color.surfaceSunken, in: Circle())
                        if step != steps.last {
                            Rectangle()
                                .fill(isNextDone(step, in: steps) ? Color.brand : Color.hairline)
                                .frame(width: 2)
                                .frame(minHeight: 20, maxHeight: .infinity)
                        }
                    }
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(title(step.status))
                            .font(.callout.weight(step.status == order.status ? .bold : .regular))
                            .foregroundStyle(step.isDone ? Color.textPrimary : Color.textSecondary)
                        if let date = step.date {
                            Text(date, format: .dateTime.weekday().day().month().hour().minute())
                                .font(.footnote)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                    .padding(.top, Spacing.xs)
                    .padding(.bottom, Spacing.lg)
                    Spacer(minLength: 0)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
                .accessibilityValue(step.isDone ? "Done" : "Not yet")
            }
        }
        .animation(Motion.standard, value: order.status)
    }

    private func isNextDone(_ step: Step, in steps: [Step]) -> Bool {
        guard let index = steps.firstIndex(of: step), index + 1 < steps.count else { return false }
        return steps[index + 1].isDone
    }
}
