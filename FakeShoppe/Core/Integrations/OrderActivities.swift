//
//  OrderActivities.swift
//  FakeShoppe
//

import ActivityKit
import Foundation
import os

/// Starts, updates and ends the Live Activity of an order. Without push (step 11.3) it
/// only moves while the app runs, so it says when it may be out of date.
@MainActor
enum OrderActivities {
    /// A demo order changes status every few minutes; past this it is probably behind.
    static let freshFor: TimeInterval = 20 * 60

    static func start(for order: Order) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled, let progress = order.progress, !progress.isDone,
              !Activity<OrderActivityAttributes>.activities.contains(where: { $0.attributes.orderID == order.id }) else { return }
        do {
            _ = try Activity.request(attributes: OrderActivityAttributes(orderID: order.id, number: order.number),
                                     content: content(progress))
        } catch {
            Logger.app.error("The Live Activity didn't start: \(String(describing: error), privacy: .public)")
        }
    }

    /// Brings running activities in step with `orders`. An order that arrived stays on the
    /// Lock Screen for a while; one that is cancelled or belongs to someone else goes at once.
    static func update(with orders: [Order]) async {
        for activity in Activity<OrderActivityAttributes>.activities {
            let order = orders.first { $0.id == activity.attributes.orderID }
            guard let progress = order?.progress else {
                await activity.end(nil, dismissalPolicy: .immediate)
                continue
            }
            if progress.isDone {
                await activity.end(content(progress), dismissalPolicy: .default)
            } else if activity.content.state != progress {
                await activity.update(content(progress))
            }
        }
    }

    private static func content(_ progress: DeliveryProgress) -> ActivityContent<DeliveryProgress> {
        ActivityContent(state: progress, staleDate: progress.isDone ? nil : .now.addingTimeInterval(freshFor))
    }
}
