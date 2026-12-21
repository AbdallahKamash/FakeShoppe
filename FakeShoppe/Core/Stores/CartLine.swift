//
//  CartLine.swift
//  FakeShoppe
//

import Foundation
import Observation

/// One product in the cart and how many of it.
nonisolated struct CartLine: Codable, Hashable, Identifiable, Sendable {
    let itemID: String
    var quantity: Int

    var id: String { itemID }
}
