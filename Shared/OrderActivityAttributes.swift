//
//  OrderActivityAttributes.swift
//  FakeShoppe
//

import ActivityKit
import Foundation

/// The Live Activity that follows an order to the door.
nonisolated struct OrderActivityAttributes: ActivityAttributes {
    typealias ContentState = DeliveryProgress

    let orderID: UUID
    let number: String
}
